package com.gogang.gogang

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.provider.CallLog
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import org.json.JSONArray
import org.json.JSONObject

/**
 * 통화 자동 기록의 휴대폰 쪽 저장소.
 *
 * - 고갱(Flutter)이 넘겨 준 고객 연락처 목록을 들고 있다가
 * - 통화 기록(CallLog)을 훑어 고객 연락처와 30초 이상 통화한 것만 "정리할 통화"로 쌓는다.
 * - 지인·모르는 번호 통화는 아무것도 남기지 않는다.
 *
 * 녹음 받아쓰기와 요약은 고갱이 화면에 있을 때 [CallAi]가 한다(휴대폰 AI 제한).
 */
object CallStore {
    private const val PREFS = "gogang_calls"
    private const val KEY_ENABLED = "enabled"
    private const val KEY_LAST_SCAN = "lastScan"
    private const val KEY_CONTACTS = "contacts"
    private const val KEY_PENDING = "pending"
    private const val KEY_DONE = "done"
    private const val CHANNEL = "calls"

    /** 이보다 짧은 통화는 건너뛴다. */
    private const val MIN_SECONDS = 30

    private fun prefs(c: Context) = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun isEnabled(c: Context) = prefs(c).getBoolean(KEY_ENABLED, false)

    fun setEnabled(c: Context, on: Boolean) {
        val p = prefs(c)
        val e = p.edit().putBoolean(KEY_ENABLED, on)
        // 켠 시점부터의 통화만 본다(예전 통화를 한꺼번에 올리지 않게).
        if (on && !p.getBoolean(KEY_ENABLED, false)) {
            e.putLong(KEY_LAST_SCAN, System.currentTimeMillis())
        }
        e.apply()
    }

    /** 숫자만 남기고 +82는 0으로. Dart의 normalizePhone과 같은 규칙. */
    fun normalize(raw: String?): String {
        var d = (raw ?: "").filter { it in '0'..'9' }
        if (d.startsWith("82") && d.length >= 11) d = "0" + d.substring(2)
        return d
    }

    fun setContacts(c: Context, list: List<Map<String, String>>) {
        val arr = JSONArray()
        for (m in list) arr.put(JSONObject(m))
        prefs(c).edit().putString(KEY_CONTACTS, arr.toString()).apply()
    }

    private fun findContact(c: Context, number: String): JSONObject? {
        val raw = prefs(c).getString(KEY_CONTACTS, null) ?: return null
        val arr = JSONArray(raw)
        var tail: JSONObject? = null
        for (i in 0 until arr.length()) {
            val o = arr.getJSONObject(i)
            val n = o.optString("number")
            if (n == number) return o
            // 지역번호·국가번호 차이만 있을 때(끝 8자리가 같으면 같은 번호로 본다).
            if (tail == null && n.length >= 8 && number.length >= 8 &&
                n.takeLast(8) == number.takeLast(8)
            ) {
                tail = o
            }
        }
        return tail
    }

    fun has(c: Context, perm: String) =
        ContextCompat.checkSelfPermission(c, perm) == PackageManager.PERMISSION_GRANTED

    @Synchronized
    fun pending(c: Context): JSONArray = JSONArray(prefs(c).getString(KEY_PENDING, "[]"))

    @Synchronized
    fun removePending(c: Context, id: String) {
        val arr = pending(c)
        val out = JSONArray()
        for (i in 0 until arr.length()) {
            val o = arr.getJSONObject(i)
            if (o.optString("id") != id) out.put(o)
        }
        val done = JSONArray(prefs(c).getString(KEY_DONE, "[]"))
        done.put(id)
        // 최근 300건만 기억한다.
        val trimmed = JSONArray()
        for (i in maxOf(0, done.length() - 300) until done.length()) trimmed.put(done.get(i))
        prefs(c).edit()
            .putString(KEY_PENDING, out.toString())
            .putString(KEY_DONE, trimmed.toString())
            .apply()
        NotificationManagerCompat.from(c).cancel(id.hashCode())
    }

    /**
     * 지난번 이후의 통화 기록을 훑어 새로 쌓인 고객 통화를 돌려준다.
     * 고객 연락처를 아직 받지 못했으면 기다린다(그사이 통화를 놓치지 않게 lastScan을 그대로 둔다).
     */
    @Synchronized
    fun scan(c: Context): List<JSONObject> {
        if (!isEnabled(c) || !has(c, Manifest.permission.READ_CALL_LOG)) return emptyList()
        val p = prefs(c)
        if (p.getString(KEY_CONTACTS, null) == null) return emptyList()
        val last = p.getLong(KEY_LAST_SCAN, System.currentTimeMillis())
        val pendingArr = pending(c)
        val known = HashSet<String>()
        for (i in 0 until pendingArr.length()) known.add(pendingArr.getJSONObject(i).optString("id"))
        val done = JSONArray(p.getString(KEY_DONE, "[]"))
        for (i in 0 until done.length()) known.add(done.optString(i))

        val added = ArrayList<JSONObject>()
        var maxDate = last
        val cursor = c.contentResolver.query(
            CallLog.Calls.CONTENT_URI,
            arrayOf(
                CallLog.Calls._ID,
                CallLog.Calls.NUMBER,
                CallLog.Calls.DATE,
                CallLog.Calls.DURATION,
                CallLog.Calls.TYPE,
            ),
            "${CallLog.Calls.DATE} > ?",
            arrayOf(last.toString()),
            "${CallLog.Calls.DATE} ASC",
        ) ?: return emptyList()
        cursor.use { cur ->
            while (cur.moveToNext()) {
                val id = cur.getLong(0).toString()
                val number = normalize(cur.getString(1))
                val date = cur.getLong(2)
                val duration = cur.getLong(3)
                val type = cur.getInt(4)
                if (date > maxDate) maxDate = date
                if (id in known) continue
                if (type != CallLog.Calls.INCOMING_TYPE && type != CallLog.Calls.OUTGOING_TYPE) continue
                if (duration < MIN_SECONDS) continue
                val contact = findContact(c, number) ?: continue
                val o = JSONObject()
                    .put("id", id)
                    .put("number", number)
                    .put("start", date)
                    .put("duration", duration)
                    .put("clientId", contact.optString("clientId"))
                    .put("clientName", contact.optString("clientName"))
                    .put("contactName", contact.optString("contactName"))
                pendingArr.put(o)
                added.add(o)
            }
        }
        p.edit()
            .putString(KEY_PENDING, pendingArr.toString())
            .putLong(KEY_LAST_SCAN, maxDate)
            .apply()
        return added
    }

    /** "○○사 김과장님 통화 · 5분 — 눌러서 기록하기" 알림. */
    fun notifyCall(c: Context, o: JSONObject) {
        val nm = NotificationManagerCompat.from(c)
        if (!nm.areNotificationsEnabled()) return
        if (Build.VERSION.SDK_INT >= 33 && !has(c, Manifest.permission.POST_NOTIFICATIONS)) return
        val sys = c.getSystemService(NotificationManager::class.java)
        if (sys.getNotificationChannel(CHANNEL) == null) {
            sys.createNotificationChannel(
                NotificationChannel(CHANNEL, "통화 자동 기록", NotificationManager.IMPORTANCE_DEFAULT),
            )
        }
        val open = PendingIntent.getActivity(
            c,
            0,
            Intent(c, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val sec = o.optLong("duration")
        val dur = if (sec < 60) "${sec}초" else "${Math.round(sec / 60.0)}분"
        val who = listOf(o.optString("clientName"), o.optString("contactName") + "님")
            .filter { it.isNotBlank() && it != "님" }
            .joinToString(" ")
        val n = NotificationCompat.Builder(c, CHANNEL)
            .setSmallIcon(android.R.drawable.ic_menu_call)
            .setContentTitle("$who 통화 · $dur")
            .setContentText("눌러서 고갱을 열면 요약해서 기록해요")
            .setContentIntent(open)
            .setAutoCancel(true)
            .build()
        try {
            nm.notify(o.optString("id").hashCode(), n)
        } catch (_: SecurityException) {
            // 알림 권한이 그사이 꺼졌다.
        }
    }
}
