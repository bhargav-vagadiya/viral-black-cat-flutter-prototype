package com.viralblackcat.viral_black_cat

import android.content.Context
import android.view.View
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

class MainActivity : FlutterActivity() {
    private var chromaViewFactory: ChromaVideoViewFactory? = null
    private var trainingYardFactory: TrainingYardViewFactory? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        chromaViewFactory = ChromaVideoViewFactory(flutterEngine)
        flutterEngine.platformViewsController.registry.registerViewFactory(
            "viral_black_cat/chroma_video", chromaViewFactory!!
        )
        trainingYardFactory = TrainingYardViewFactory(flutterEngine)
        flutterEngine.platformViewsController.registry.registerViewFactory(
            "bonk_rush/training_yard", trainingYardFactory!!
        )
    }

    override fun onPause() {
        chromaViewFactory?.pauseAll()
        trainingYardFactory?.pauseAll()
        super.onPause()
    }

    override fun onResume() {
        super.onResume()
        chromaViewFactory?.resumeAll()
        trainingYardFactory?.resumeAll()
    }
}

private class TrainingYardViewFactory(
    private val engine: FlutterEngine
) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
    private val activeViews = mutableSetOf<FilamentTrainingYardPlatformView>()

    override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
        val channel = MethodChannel(
            engine.dartExecutor.binaryMessenger,
            "bonk_rush/training_yard/$viewId"
        )
        return FilamentTrainingYardPlatformView(context, channel) { activeViews.remove(it) }
            .also { activeViews.add(it) }
    }

    fun pauseAll() = activeViews.toList().forEach { it.pauseForLifecycle() }
    fun resumeAll() = activeViews.toList().forEach { it.resumeForLifecycle() }
}

private class ChromaVideoViewFactory(
    private val engine: FlutterEngine
) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
    private val activeViews = mutableMapOf<Int, ChromaVideoPlatformView>()

    override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
        val values = args as? Map<*, *>
        val video = values?.get("video") as? String ?: "bonking_cat.mp4"
        val loop = values?.get("loop") as? Boolean ?: true
        val channel = MethodChannel(
            engine.dartExecutor.binaryMessenger,
            "viral_black_cat/chroma_video/$viewId"
        )
        val platformView = ChromaVideoPlatformView(context, video, loop, channel) {
            activeViews.remove(viewId)
        }
        activeViews[viewId] = platformView
        return platformView
    }

    fun pauseAll() = activeViews.values.toList().forEach { it.pauseForLifecycle() }
    fun resumeAll() = activeViews.values.toList().forEach { it.resumeForLifecycle() }
}

private class ChromaVideoPlatformView(
    context: Context,
    video: String,
    loop: Boolean,
    private val channel: MethodChannel,
    private val onDispose: () -> Unit
) : PlatformView, MethodChannel.MethodCallHandler {
    private val surface = ChromaVideoSurface(context, video, loop)

    init { channel.setMethodCallHandler(this) }

    override fun getView(): View = surface

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getPlaybackSnapshot" -> {
                val state = surface.playbackSnapshot()
                result.success(mapOf(
                    "prepared" to state.prepared,
                    "playing" to state.playing,
                    "positionMs" to state.positionMs,
                    "durationMs" to state.durationMs
                ))
            }
            "pause" -> { surface.pauseForGameplay(); result.success(null) }
            "resume" -> { surface.resumeForGameplay(); result.success(null) }
            else -> result.notImplemented()
        }
    }

    fun pauseForLifecycle() = surface.pauseForLifecycle()
    fun resumeForLifecycle() = surface.resumeForLifecycle()

    override fun dispose() {
        channel.setMethodCallHandler(null)
        onDispose()
        surface.release()
    }
}
