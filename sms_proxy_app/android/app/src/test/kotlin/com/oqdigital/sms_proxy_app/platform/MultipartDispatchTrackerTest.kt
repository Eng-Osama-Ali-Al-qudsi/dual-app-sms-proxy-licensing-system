package com.oqdigital.sms_proxy_app.platform

import android.app.Activity
import com.oqdigital.sms_proxy_app.models.DispatchLedgerStates
import com.oqdigital.sms_proxy_app.models.SmsErrorCodes
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class MultipartDispatchTrackerTest {

    private fun initial(totalParts: Int) = MultipartDispatchTracker.State(
        totalParts = totalParts,
        okParts = 0,
        failedParts = 0,
        reportedParts = emptySet(),
        state = DispatchLedgerStates.DISPATCH_STARTED,
    )

    @Test
    fun multipart_onlyMarksSentWhenAllPartsSucceed() {
        var s = initial(totalParts = 3)

        s = MultipartDispatchTracker.applyPartResult(s, 0, true, Activity.RESULT_OK, null)
        assertEquals(DispatchLedgerStates.DISPATCH_STARTED, s.state)

        s = MultipartDispatchTracker.applyPartResult(s, 1, true, Activity.RESULT_OK, null)
        assertEquals(DispatchLedgerStates.DISPATCH_STARTED, s.state)

        s = MultipartDispatchTracker.applyPartResult(s, 2, true, Activity.RESULT_OK, null)
        assertEquals(DispatchLedgerStates.SENT_OK, s.state)
        assertNull(s.errorCode)
    }

    @Test
    fun multipart_partialFailure_okThenFail_marksAmbiguousNoAutoRetry() {
        var s = initial(totalParts = 2)

        s = MultipartDispatchTracker.applyPartResult(s, 0, true, Activity.RESULT_OK, null)
        assertEquals(DispatchLedgerStates.DISPATCH_STARTED, s.state)

        s = MultipartDispatchTracker.applyPartResult(
            s,
            1,
            false,
            4,
            SmsErrorCodes.SEND_FAILED_NO_SERVICE,
        )
        assertEquals(DispatchLedgerStates.AMBIGUOUS_NO_AUTO_RETRY, s.state)
        assertEquals(SmsErrorCodes.DISPATCH_AMBIGUOUS_NO_AUTO_RETRY, s.errorCode)
    }

    @Test
    fun multipart_partialFailure_failThenOk_waitsAndMarksAmbiguousNoAutoRetry() {
        var s = initial(totalParts = 2)

        s = MultipartDispatchTracker.applyPartResult(
            s,
            0,
            false,
            4,
            SmsErrorCodes.SEND_FAILED_NO_SERVICE,
        )
        assertEquals(DispatchLedgerStates.DISPATCH_STARTED, s.state)

        s = MultipartDispatchTracker.applyPartResult(s, 1, true, Activity.RESULT_OK, null)
        assertEquals(DispatchLedgerStates.AMBIGUOUS_NO_AUTO_RETRY, s.state)
        assertEquals(SmsErrorCodes.DISPATCH_AMBIGUOUS_NO_AUTO_RETRY, s.errorCode)
    }

    @Test
    fun multipart_allPartsFail_marksSendFailedConfirmed() {
        var s = initial(totalParts = 2)

        s = MultipartDispatchTracker.applyPartResult(
            s,
            0,
            false,
            4,
            SmsErrorCodes.SEND_FAILED_NO_SERVICE,
        )
        assertEquals(DispatchLedgerStates.DISPATCH_STARTED, s.state)

        s = MultipartDispatchTracker.applyPartResult(
            s,
            1,
            false,
            4,
            SmsErrorCodes.SEND_FAILED_NO_SERVICE,
        )
        assertEquals(DispatchLedgerStates.SEND_FAILED_CONFIRMED, s.state)
        assertEquals(SmsErrorCodes.SEND_FAILED_NO_SERVICE, s.errorCode)
    }

    @Test
    fun duplicatePartCallback_isIgnoredIdempotently() {
        var s = initial(totalParts = 2)

        s = MultipartDispatchTracker.applyPartResult(s, 0, true, Activity.RESULT_OK, null)
        val afterDup = MultipartDispatchTracker.applyPartResult(s, 0, true, Activity.RESULT_OK, null)

        assertEquals(1, afterDup.okParts)
        assertEquals(DispatchLedgerStates.DISPATCH_STARTED, afterDup.state)
    }
}
