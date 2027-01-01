package io.github.johnnyjack123.maps

import android.Manifest
import android.app.Activity
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.os.Build
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import android.view.WindowManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

/** The voice of the navigation and a screen that stays on, for `guidance_device.dart`. */
class Guidance(private val activity: Activity, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler {
    private val channel = MethodChannel(messenger, "maps/guidance")
    private val audio = activity.getSystemService(AudioManager::class.java)
    private val attributes = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_ASSISTANCE_NAVIGATION_GUIDANCE)
        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
        .build()

    // The methods of AudioManager that work before Android 8 are deprecated, and music that
    // stays loud there is no reason to keep both.
    private val focus = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
        AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK)
            .setAudioAttributes(attributes)
            .build()
    } else {
        null
    }

    private var speech: TextToSpeech? = null

    /** What to do once [speech] has started, or null if it has. */
    private var waiting: MutableList<(isReady: Boolean) -> Unit>? = null

    @Volatile
    private var sentence = 0

    init {
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "begin" -> begin(call.arguments as String, result)
            "speak" -> {
                speak(call.arguments as String)
                result.success(null)
            }
            "hush" -> {
                speech?.stop()
                result.success(null)
            }
            "end" -> {
                activity.window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        speech?.shutdown()
        speech = null
    }

    private fun begin(language: String, result: MethodChannel.Result) {
        activity.window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        askForNotifications()
        val locale = Locale.forLanguageTag(language)
        val answer = { isReady: Boolean ->
            result.success(isReady && speech?.let { use(it, locale) } == true)
        }
        if (speech != null) {
            waiting?.add(answer) ?: answer(true)
            return
        }
        waiting = mutableListOf(answer)
        speech = TextToSpeech(activity) { status ->
            // Posted, because a missing engine answers before the constructor returns.
            activity.window.decorView.post { onStarted(status == TextToSpeech.SUCCESS) }
        }
    }

    private fun onStarted(isReady: Boolean) {
        val answers = waiting ?: return
        waiting = null
        // A failed engine never recovers, so the next start tries a new one.
        if (!isReady) speech = null
        answers.forEach { it(isReady) }
    }

    private fun use(speech: TextToSpeech, locale: Locale): Boolean {
        speech.setAudioAttributes(attributes)
        speech.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
            override fun onStart(id: String) = Unit
            override fun onDone(id: String) = finish(id)
            override fun onStop(id: String, interrupted: Boolean) = finish(id)
            override fun onError(id: String, code: Int) = finish(id)

            @Deprecated("Deprecated in Java")
            override fun onError(id: String) = finish(id)
        })
        return speech.setLanguage(locale) >= TextToSpeech.LANG_AVAILABLE
    }

    private fun speak(text: String) {
        val speech = speech ?: return
        // Turns music down instead of stopping it.
        if (focus != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            audio.requestAudioFocus(focus)
        }
        sentence++
        speech.speak(text, TextToSpeech.QUEUE_ADD, null, sentence.toString())
    }

    /** Music gets loud again once nothing else waits to be said. */
    private fun finish(id: String) {
        if (id != sentence.toString()) return
        if (focus != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            audio.abandonAudioFocusRequest(focus)
        }
    }

    /** Navigation works without, but then nothing shows that it goes on in the background. */
    private fun askForNotifications() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return
        val permission = Manifest.permission.POST_NOTIFICATIONS
        if (activity.checkSelfPermission(permission) != PackageManager.PERMISSION_GRANTED) {
            activity.requestPermissions(arrayOf(permission), NOTIFICATION_REQUEST)
        }
    }

    private companion object {
        /** Nobody waits for the answer, it only has to differ from the codes of the plugins. */
        const val NOTIFICATION_REQUEST = 7301
    }
}
