package com.gogang.gogang

import android.Manifest
import android.content.ContentUris
import android.content.Context
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import android.util.Log
import com.google.mlkit.genai.common.DownloadStatus
import com.google.mlkit.genai.common.FeatureStatus
import com.google.mlkit.genai.common.GenAiException
import com.google.mlkit.genai.common.audio.AudioSource
import com.google.mlkit.genai.prompt.Generation
import com.google.mlkit.genai.prompt.GenerativeModel
import com.google.mlkit.genai.prompt.TextPart
import com.google.mlkit.genai.prompt.generateContentRequest
import com.google.mlkit.genai.speechrecognition.SpeechRecognition
import com.google.mlkit.genai.speechrecognition.SpeechRecognizer
import com.google.mlkit.genai.speechrecognition.SpeechRecognizerOptions
import com.google.mlkit.genai.speechrecognition.SpeechRecognizerResponse
import com.google.mlkit.genai.speechrecognition.speechRecognizerOptions
import com.google.mlkit.genai.speechrecognition.speechRecognizerRequest
import java.util.Locale
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.flow.transformWhile
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import kotlinx.coroutines.withTimeout

/** Dart 쪽으로 넘기는 실패 이유. call_bridge.dart와 이름이 같아야 한다. */
class AiFailure(val code: String, message: String? = null) : Exception(message)

/**
 * 휴대폰 안 AI(ML Kit GenAI): 통화 녹음 받아쓰기와 요약.
 * 안드로이드가 이 AI를 앱이 화면에 있을 때만 쓰게 하므로 고갱이 열려 있을 때 부른다.
 */
object CallAi {
    private const val TAG = "GogangCallAi"
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Default)
    private var speech: SpeechRecognizer? = null
    private var speechMode = -1
    private var prompt: GenerativeModel? = null
    @Volatile private var downloadingSpeech = false
    @Volatile private var downloadingPrompt = false

    const val AICORE = "com.google.android.aicore"

    /**
     * 휴대폰 AI 앱(Android AICore)이 출고용 빈 버전("stub")이면 AI를 부를 수 없다.
     * Play 스토어에서 업데이트하면 풀린다(S26 울트라에서 확인한 경우, 2027-01-01).
     */
    fun aiCoreNeedsUpdate(c: Context): Boolean = try {
        val info = c.packageManager.getPackageInfo(AICORE, 0)
        (info.versionName ?: "").contains("stub", ignoreCase = true)
    } catch (_: Exception) {
        false
    }

    private fun statusName(s: Int) = when (s) {
        FeatureStatus.AVAILABLE -> "available"
        FeatureStatus.DOWNLOADABLE -> "downloadable"
        FeatureStatus.DOWNLOADING -> "downloading"
        FeatureStatus.UNAVAILABLE -> "unavailable"
        else -> "unknown"
    }

    fun codeOf(e: Throwable): String {
        if (e is AiFailure) return e.code
        val g = e as? GenAiException ?: (e.cause as? GenAiException) ?: return "other"
        return when (g.errorCode) {
            GenAiException.ErrorCode.BACKGROUND_USE_BLOCKED -> "background"
            GenAiException.ErrorCode.BUSY,
            GenAiException.ErrorCode.PER_APP_BATTERY_USE_QUOTA_EXCEEDED -> "busy"
            // 606 FEATURE_NOT_FOUND: AICore가 아직 구글에서 기능 설정을 다 받지 못했다
            // (AICore 업데이트 직후에 흔함, 몇 분~몇 시간 뒤 풀림). S26 울트라에서 확인.
            GenAiException.ErrorCode.FEATURE_NOT_FOUND,
            GenAiException.ErrorCode.NOT_ENOUGH_DISK_SPACE -> "not_ready"
            GenAiException.ErrorCode.NOT_AVAILABLE,
            GenAiException.ErrorCode.NOT_SUPPORTED,
            GenAiException.ErrorCode.AICORE_INCOMPATIBLE,
            GenAiException.ErrorCode.NEEDS_SYSTEM_UPDATE -> "unavailable"
            else -> when (g.aiCoreErrorCode) {
                601 -> "needs_update"
                606 -> "not_ready"
                else -> "other"
            }
        }
    }

    private fun newSpeech(mode: Int) = SpeechRecognition.getClient(
        speechRecognizerOptions {
            locale = Locale.KOREA
            preferredMode = mode
        },
    )

    /** 고급(Gemini Nano) 모드를 먼저 쓰고, 안 되면 기본 모드. */
    private suspend fun speechClient(): Pair<SpeechRecognizer, Int> {
        speech?.let { return it to it.checkStatus() }
        var status = FeatureStatus.UNAVAILABLE
        var preparing = false
        for (mode in listOf(
            SpeechRecognizerOptions.Mode.MODE_ADVANCED,
            SpeechRecognizerOptions.Mode.MODE_BASIC,
        )) {
            val c = newSpeech(mode)
            status = try {
                c.checkStatus()
            } catch (e: Exception) {
                Log.w(TAG, "speech checkStatus(mode=$mode) failed", e)
                if (codeOf(e) == "not_ready") preparing = true
                FeatureStatus.UNAVAILABLE
            }
            if (status != FeatureStatus.UNAVAILABLE) {
                speech = c
                speechMode = mode
                return c to status
            }
            c.close()
        }
        throw AiFailure(if (preparing) "not_ready" else "unavailable")
    }

    private fun promptClient(): GenerativeModel =
        prompt ?: Generation.getClient().also { prompt = it }

    suspend fun status(c: Context): Map<String, String> {
        if (aiCoreNeedsUpdate(c)) return mapOf("speech" to "needs_update", "prompt" to "needs_update")
        fun failed(e: Exception, what: String): String {
            Log.w(TAG, "$what status failed", e)
            return when (codeOf(e)) {
                "unavailable" -> "unavailable"
                "not_ready" -> "preparing"
                "needs_update" -> "needs_update"
                else -> "unknown"
            }
        }
        val s = try {
            statusName(speechClient().second)
        } catch (e: Exception) {
            failed(e, "speech")
        }
        val p = try {
            statusName(promptClient().checkStatus())
        } catch (e: Exception) {
            failed(e, "prompt")
        }
        return mapOf(
            "speech" to if (downloadingSpeech && s == "downloadable") "downloading" else s,
            "prompt" to if (downloadingPrompt && p == "downloadable") "downloading" else p,
        )
    }

    /** 내려받을 수 있는 모델을 내려받기 시작한다(끝날 때까지 기다리지 않는다). */
    fun prepare() {
        scope.launch {
            try {
                val (c, st) = speechClient()
                if (st == FeatureStatus.DOWNLOADABLE && !downloadingSpeech) {
                    downloadingSpeech = true
                    try {
                        c.download().transformWhile { emit(it); it !is DownloadStatus.DownloadCompleted && it !is DownloadStatus.DownloadFailed }
                            .collect {}
                    } finally {
                        downloadingSpeech = false
                    }
                }
            } catch (_: Exception) {
            }
        }
        scope.launch {
            try {
                val m = promptClient()
                if (m.checkStatus() == FeatureStatus.DOWNLOADABLE && !downloadingPrompt) {
                    downloadingPrompt = true
                    try {
                        m.download().transformWhile { emit(it); it !is DownloadStatus.DownloadCompleted && it !is DownloadStatus.DownloadFailed }
                            .collect {}
                    } finally {
                        downloadingPrompt = false
                    }
                }
            } catch (_: Exception) {
            }
        }
    }

    /**
     * 통화 시작 시각·길이로 삼성 전화 앱의 녹음 파일(Recordings/Call, m4a)을 찾는다.
     * 녹음 파일은 통화가 끝날 때 저장되므로 끝난 시각에 가장 가까운 것을 고른다.
     */
    fun findRecording(c: Context, startMs: Long, durationSec: Long): Uri? {
        val audioPerm = if (Build.VERSION.SDK_INT >= 33) {
            Manifest.permission.READ_MEDIA_AUDIO
        } else {
            Manifest.permission.READ_EXTERNAL_STORAGE
        }
        if (!CallStore.has(c, audioPerm)) throw AiFailure("permission")
        val startSec = startMs / 1000
        val endSec = startSec + durationSec
        val base = MediaStore.Audio.Media.getContentUri(MediaStore.VOLUME_EXTERNAL)
        val projection = arrayOf(
            MediaStore.Audio.Media._ID,
            MediaStore.Audio.Media.DISPLAY_NAME,
            MediaStore.Audio.Media.RELATIVE_PATH,
            MediaStore.Audio.Media.DATE_ADDED,
            MediaStore.Audio.Media.DATE_MODIFIED,
            MediaStore.Audio.Media.DURATION,
        )
        val sel = "(${MediaStore.Audio.Media.DATE_ADDED} BETWEEN ? AND ?) OR " +
            "(${MediaStore.Audio.Media.DATE_MODIFIED} BETWEEN ? AND ?)"
        val from = (startSec - 60).toString()
        val to = (endSec + 900).toString()
        var best: Uri? = null
        var bestScore = Long.MAX_VALUE
        c.contentResolver.query(base, projection, sel, arrayOf(from, to, from, to), null)?.use { cur ->
            while (cur.moveToNext()) {
                val name = cur.getString(1) ?: ""
                val path = cur.getString(2) ?: ""
                val looksLikeCall = path.contains("call", ignoreCase = true) ||
                    name.contains("통화") || name.contains("call", ignoreCase = true)
                if (!looksLikeCall) continue
                val modified = maxOf(cur.getLong(3), cur.getLong(4))
                val lenMs = cur.getLong(5)
                if (lenMs > 0 && durationSec > 0) {
                    val diff = Math.abs(lenMs / 1000 - durationSec)
                    if (diff > maxOf(30, durationSec / 5)) continue
                }
                val score = Math.abs(modified - endSec)
                if (score < bestScore) {
                    bestScore = score
                    best = ContentUris.withAppendedId(base, cur.getLong(0))
                }
            }
        }
        return best
    }

    /** 녹음을 받아쓴다. 녹음이 없으면 null. */
    suspend fun transcribe(c: Context, startMs: Long, durationSec: Long): String? {
        val uri = withContext(Dispatchers.IO) { findRecording(c, startMs, durationSec) } ?: return null
        val (client, st) = speechClient()
        when (st) {
            FeatureStatus.AVAILABLE -> {}
            FeatureStatus.UNAVAILABLE -> throw AiFailure("unavailable")
            else -> {
                prepare()
                throw AiFailure("not_ready")
            }
        }
        val text = StringBuilder()
        AudioSource.fromUri(c, uri).use { src ->
            val req = speechRecognizerRequest { audioSource = src }
            // 아주 긴 통화도 30분이면 끝난다고 본다.
            withTimeout(30 * 60 * 1000L) {
                client.startRecognition(req)
                    .transformWhile { emit(it); it !is SpeechRecognizerResponse.CompletedResponse }
                    .collect { r ->
                        when (r) {
                            is SpeechRecognizerResponse.FinalTextResponse -> {
                                val t = r.text.trim()
                                if (t.isNotEmpty()) text.append(t).append(' ')
                            }
                            is SpeechRecognizerResponse.ErrorResponse -> throw r.e
                            else -> {}
                        }
                    }
            }
        }
        return text.toString().trim()
    }

    /** 휴대폰 AI(Gemini Nano)에게 글을 주고 답을 받는다. */
    suspend fun generate(text: String): String {
        val m = promptClient()
        when (m.checkStatus()) {
            FeatureStatus.AVAILABLE -> {}
            FeatureStatus.UNAVAILABLE -> throw AiFailure("unavailable")
            else -> {
                prepare()
                throw AiFailure("not_ready")
            }
        }
        val res = m.generateContent(
            generateContentRequest(TextPart(text)) {
                temperature = 0.2f
                maxOutputTokens = 512
            },
        )
        return res.candidates.firstOrNull()?.text ?: ""
    }
}
