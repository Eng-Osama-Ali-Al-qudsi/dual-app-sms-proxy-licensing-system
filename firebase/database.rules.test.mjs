import { readFileSync } from 'node:fs';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  get,
  ref,
  runTransaction,
  serverTimestamp,
  set,
  update,
} from 'firebase/database';

/**
 * Firebase Realtime Database Security Rules Test Suite.
 *
 * REQUIRES: Firebase CLI + RTDB Emulator + `npm install` inside `firebase/`.
 * Run via:  npm run test:rules
 *
 * Status in Stage 4 without Firebase CLI installed: NOT EXECUTED (BLOCKED).
 */

const ADMIN_UID = 'admin_uid_001';
const GATEWAY_OWNER_UID = 'gw_owner_uid_001';
const CLIENT_UID = 'client_uid_001';
const OTHER_UID = 'other_uid_002';

const GATEWAY_ID = 'gateway_0001';
const DEVICE_ID = 'device_00001';
const LICENSE_ID = 'license_0001';
const REQUEST_ID = 'sms_req_0001';
const FUTURE_MS = Date.now() + 30 * 24 * 60 * 60 * 1000;
const PAST_MS = Date.now() - 24 * 60 * 60 * 1000;

const testEnv = await initializeTestEnvironment({
  projectId: 'demo-sms-proxy',
  database: {
    rules: readFileSync('firebase_rtdb_rules.json', 'utf8'),
    host: '127.0.0.1',
    port: 9000,
  },
});

async function seedBaseData() {
  await testEnv.clearDatabase();
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.database();
    await set(ref(db), {
      administrators: {
        [ADMIN_UID]: {
          active: true,
          role: 'admin',
          display_name: 'Test Admin',
          created_at: 1000,
        },
      },
      gateways: {
        [GATEWAY_ID]: {
          gateway_id: GATEWAY_ID,
          owner_uid: GATEWAY_OWNER_UID,
          name: 'Primary Gateway',
          phone_e164: '+967770000001',
          status: 'active',
          online: true,
          last_heartbeat_at: 1000,
          max_sms_per_minute: 10,
          created_at: 1000,
          updated_at: 1000,
        },
      },
      gateway_phone_index: {
        '+967770000001': {
          gateway_id: GATEWAY_ID,
          active: true,
          updated_at: 1000,
        },
      },
      devices: {
        [DEVICE_ID]: {
          device_id: DEVICE_ID,
          owner_uid: CLIENT_UID,
          gateway_id: GATEWAY_ID,
          license_id: LICENSE_ID,
          device_label: 'Client Handset',
          approval_status: 'approved',
          approved_by: ADMIN_UID,
          approved_at: 1000,
          created_at: 1000,
          updated_at: 1000,
        },
      },
      licenses: {
        [LICENSE_ID]: {
          license_id: LICENSE_ID,
          user_id: CLIENT_UID,
          device_id: DEVICE_ID,
          product_id: 'sms_proxy_pro',
          status: 'trial',
          activated_at: 1000,
          expires_at: FUTURE_MS,
          revision: 1,
          updated_by: ADMIN_UID,
          updated_at: 1000,
        },
      },
    });
  });
}

let passed = 0;
async function check(name, fn) {
  await fn();
  console.log(`PASS: ${name}`);
  passed++;
}

try {
  await seedBaseData();

  const anonDb = testEnv.unauthenticatedContext().database();
  const adminDb = testEnv.authenticatedContext(ADMIN_UID).database();
  const gwDb = testEnv.authenticatedContext(GATEWAY_OWNER_UID).database();
  const clientDb = testEnv.authenticatedContext(CLIENT_UID).database();
  const otherDb = testEnv.authenticatedContext(OTHER_UID).database();

  await check('unauthenticated cannot read root or sms_queue', async () => {
    await assertFails(get(ref(anonDb, '/')));
    await assertFails(get(ref(anonDb, `sms_queue/${REQUEST_ID}`)));
  });

  await check('client cannot self-assign admin role', async () => {
    await assertFails(
      set(ref(clientDb, `administrators/${CLIENT_UID}`), {
        active: true,
        role: 'admin',
        created_at: serverTimestamp(),
      }),
    );
  });

  await check('client cannot approve own device request', async () => {
    const reqId = 'dev_req_0001';
    await assertSucceeds(
      set(ref(clientDb, `device_requests/${reqId}`), {
        request_id: reqId,
        user_id: CLIENT_UID,
        device_id: 'new_device_01',
        gateway_id: GATEWAY_ID,
        product_id: 'sms_proxy_pro',
        status: 'pending',
        requested_at: serverTimestamp(),
      }),
    );
    await assertFails(
      update(ref(clientDb, `device_requests/${reqId}`), {
        status: 'approved',
        reviewed_by: CLIENT_UID,
        reviewed_at: serverTimestamp(),
      }),
    );
    await assertSucceeds(
      update(ref(adminDb, `device_requests/${reqId}`), {
        status: 'approved',
        reviewed_by: ADMIN_UID,
        reviewed_at: serverTimestamp(),
      }),
    );
  });

  await check('client cannot modify license status or expiration', async () => {
    await assertFails(
      update(ref(clientDb, `licenses/${LICENSE_ID}`), {
        status: 'active',
        expires_at: FUTURE_MS + 999999,
        revision: 2,
        updated_at: serverTimestamp(),
      }),
    );
  });

  await check('authorized client can queue SMS; cannot forge sent; other user cannot read', async () => {
    await assertSucceeds(
      set(ref(clientDb, `sms_queue/${REQUEST_ID}`), {
        request_id: REQUEST_ID,
        user_id: CLIENT_UID,
        gateway_id: GATEWAY_ID,
        device_id: DEVICE_ID,
        license_id: LICENSE_ID,
        destination_phone: '+967770000099',
        message_body: 'Verification code test',
        status: 'queued',
        processing_attempts: 0,
        created_at: serverTimestamp(),
        updated_at: serverTimestamp(),
      }),
    );
    await assertFails(get(ref(otherDb, `sms_queue/${REQUEST_ID}`)));
    await assertFails(
      update(ref(clientDb, `sms_queue/${REQUEST_ID}`), {
        status: 'sent',
        sent_at: serverTimestamp(),
        updated_at: serverTimestamp(),
      }),
    );
  });

  await check('gateway owner atomically claims queued -> processing -> dispatch_started_at -> sent', async () => {
    const claimToken = 'claim_token_abc123';
    const tx1 = await runTransaction(
      ref(gwDb, `sms_queue/${REQUEST_ID}`),
      (current) => {
        if (!current || current.status !== 'queued') return current;
        return {
          ...current,
          status: 'processing',
          claim_token: claimToken,
          claimed_at: serverTimestamp(),
          processing_attempts: current.processing_attempts + 1,
          updated_at: serverTimestamp(),
        };
      },
    );
    if (!tx1.committed) throw new Error('Expected atomic claim commit');

    // Cannot jump to sent before recording dispatch_started_at.
    await assertFails(
      update(ref(gwDb, `sms_queue/${REQUEST_ID}`), {
        status: 'sent',
        claim_token: claimToken,
        sent_intent_result: 'ok',
        sent_at: serverTimestamp(),
        updated_at: serverTimestamp(),
      }),
    );

    // Record dispatch_started_at strictly before invoking SmsManager.
    await assertSucceeds(
      update(ref(gwDb, `sms_queue/${REQUEST_ID}`), {
        dispatch_started_at: serverTimestamp(),
        updated_at: serverTimestamp(),
      }),
    );

    // Cannot move to retry_pending once dispatch_started_at exists without proven sentIntent failure.
    await assertFails(
      update(ref(gwDb, `sms_queue/${REQUEST_ID}`), {
        status: 'retry_pending',
        claim_token: claimToken,
        failure_reason: 'transient_timeout',
        updated_at: serverTimestamp(),
      }),
    );

    // Allowed to transition to sent only with dispatch_started_at intact and sent_intent_result == 'ok'.
    await assertSucceeds(
      update(ref(gwDb, `sms_queue/${REQUEST_ID}`), {
        status: 'sent',
        claim_token: claimToken,
        sent_intent_result: 'ok',
        sent_at: serverTimestamp(),
        updated_at: serverTimestamp(),
      }),
    );
  });

  await check('dispatch_started_at blocks stale retry_pending, allows ambiguous failed, and permits retry only on proven sentIntent failure', async () => {
    const reqAmbig = 'sms_req_ambig_01';
    const claimA = 'claim_token_ambig1';
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      await set(ref(ctx.database(), `sms_queue/${reqAmbig}`), {
        request_id: reqAmbig,
        user_id: CLIENT_UID,
        gateway_id: GATEWAY_ID,
        device_id: DEVICE_ID,
        license_id: LICENSE_ID,
        destination_phone: '+967770000099',
        message_body: 'Ambiguous test',
        status: 'processing',
        claim_token: claimA,
        claimed_at: Date.now() - 180000,
        dispatch_started_at: Date.now() - 170000,
        processing_attempts: 1,
        created_at: 1000,
        updated_at: 1000,
      });
    });

    // Even after lease timeout (>120s), cannot move to retry_pending automatically.
    await assertFails(
      update(ref(gwDb, `sms_queue/${reqAmbig}`), {
        status: 'retry_pending',
        claim_token: 'other_worker_token',
        failure_reason: 'stale_lease',
        updated_at: serverTimestamp(),
      }),
    );

    // Can mark failed with exact reason dispatch_ambiguous_no_auto_retry.
    await assertSucceeds(
      update(ref(gwDb, `sms_queue/${reqAmbig}`), {
        status: 'failed',
        claim_token: 'other_worker_token',
        failure_reason: 'dispatch_ambiguous_no_auto_retry',
        updated_at: serverTimestamp(),
      }),
    );

    // Proven sentIntent failure MAY transition to retry_pending and be re-claimed cleanly.
    const reqProven = 'sms_req_proven_01';
    const claimP = 'claim_token_proven1';
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      await set(ref(ctx.database(), `sms_queue/${reqProven}`), {
        request_id: reqProven,
        user_id: CLIENT_UID,
        gateway_id: GATEWAY_ID,
        device_id: DEVICE_ID,
        license_id: LICENSE_ID,
        destination_phone: '+967770000099',
        message_body: 'Proven fail test',
        status: 'processing',
        claim_token: claimP,
        claimed_at: Date.now() - 5000,
        dispatch_started_at: Date.now() - 3000,
        processing_attempts: 1,
        created_at: 1000,
        updated_at: 1000,
      });
    });

    await assertSucceeds(
      update(ref(gwDb, `sms_queue/${reqProven}`), {
        status: 'retry_pending',
        claim_token: claimP,
        sent_intent_result: 'failed',
        sent_result_code: 4,
        failure_reason: 'RESULT_ERROR_NO_SERVICE',
        updated_at: serverTimestamp(),
      }),
    );

    await assertSucceeds(
      update(ref(gwDb, `sms_queue/${reqProven}`), {
        status: 'processing',
        claim_token: 'claim_token_proven2',
        claimed_at: serverTimestamp(),
        processing_attempts: 2,
        dispatch_started_at: null,
        sent_intent_result: null,
        sent_result_code: null,
        updated_at: serverTimestamp(),
      }),
    );

    // Force-injected retry_pending that kept dispatch_started_at without proven failure CANNOT be re-claimed.
    const reqBlockedReclaim = 'sms_req_noreclaim';
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      await set(ref(ctx.database(), `sms_queue/${reqBlockedReclaim}`), {
        request_id: reqBlockedReclaim,
        user_id: CLIENT_UID,
        gateway_id: GATEWAY_ID,
        device_id: DEVICE_ID,
        license_id: LICENSE_ID,
        destination_phone: '+967770000099',
        message_body: 'Blocked reclaim test',
        status: 'retry_pending',
        claim_token: 'claim_old_token',
        claimed_at: 1000,
        dispatch_started_at: 1500,
        processing_attempts: 1,
        failure_reason: 'manual_bad_state',
        created_at: 1000,
        updated_at: 1000,
      });
    });
    await assertFails(
      update(ref(gwDb, `sms_queue/${reqBlockedReclaim}`), {
        status: 'processing',
        claim_token: 'claim_new_token',
        claimed_at: serverTimestamp(),
        processing_attempts: 2,
        dispatch_started_at: null,
        updated_at: serverTimestamp(),
      }),
    );
  });

  await check('expired license blocks creating new SMS request', async () => {
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      await update(ref(ctx.database(), `licenses/${LICENSE_ID}`), {
        expires_at: PAST_MS,
      });
    });
    await assertFails(
      set(ref(clientDb, 'sms_queue/sms_req_expired'), {
        request_id: 'sms_req_expired',
        user_id: CLIENT_UID,
        gateway_id: GATEWAY_ID,
        device_id: DEVICE_ID,
        license_id: LICENSE_ID,
        destination_phone: '+967770000099',
        message_body: 'Should be rejected',
        status: 'queued',
        processing_attempts: 0,
        created_at: serverTimestamp(),
        updated_at: serverTimestamp(),
      }),
    );
  });

  await check('audit_logs are append-only and reject message_body PII', async () => {
    await assertFails(
      set(ref(clientDb, 'audit_logs/log_bad_001'), {
        log_id: 'log_bad_001',
        actor_uid: CLIENT_UID,
        event_type: 'sms_queued',
        target_type: 'sms_queue',
        target_id: REQUEST_ID,
        outcome: 'success',
        message_body: 'MUST BE REJECTED',
        created_at: serverTimestamp(),
      }),
    );
    await assertSucceeds(
      set(ref(clientDb, 'audit_logs/log_ok_0001'), {
        log_id: 'log_ok_0001',
        actor_uid: CLIENT_UID,
        event_type: 'sms_queued',
        target_type: 'sms_queue',
        target_id: REQUEST_ID,
        outcome: 'success',
        created_at: serverTimestamp(),
      }),
    );
    await assertFails(
      update(ref(clientDb, 'audit_logs/log_ok_0001'), { outcome: 'failed' }),
    );
    await assertFails(get(ref(clientDb, 'audit_logs/log_ok_0001')));
    await assertSucceeds(get(ref(adminDb, 'audit_logs/log_ok_0001')));
  });

  console.log(`\nALL ${passed} FIREBASE RTDB RULES TESTS PASSED`);
} finally {
  await testEnv.cleanup();
}
