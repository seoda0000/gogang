package com.gogang.gogang

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.telephony.TelephonyManager

/**
 * 통화가 끝나면(전화 상태가 "대기"로 돌아오면) 통화 기록을 훑어
 * 고객 연락처와의 통화가 있으면 알림을 띄운다. 고갱이 꺼져 있어도 동작한다.
 */
class CallStateReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != TelephonyManager.ACTION_PHONE_STATE_CHANGED) return
        if (intent.getStringExtra(TelephonyManager.EXTRA_STATE) != TelephonyManager.EXTRA_STATE_IDLE) return
        if (!CallStore.isEnabled(context)) return
        val app = context.applicationContext
        val result = goAsync()
        Thread {
            try {
                // 통화 기록에 방금 통화가 적힐 때까지 조금 기다린다.
                Thread.sleep(4000)
                for (o in CallStore.scan(app)) CallStore.notifyCall(app, o)
            } catch (_: Exception) {
                // 다음에 고갱을 열 때 다시 훑으므로 여기서는 넘어간다.
            } finally {
                result.finish()
            }
        }.start()
    }
}
