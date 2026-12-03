package com.viralblackcat.viral_black_cat

import android.content.Context
import android.os.Bundle
import android.view.View
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

class MainActivity : FlutterActivity() {
    private var chromaViewFactory: ChromaVideoViewFactory? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        chromaViewFactory = ChromaVideoViewFactory()
        flutterEngine.platformViewsController.registry.registerViewFactory(
            "viral_black_cat/chroma_video",
            chromaViewFactory!!
        )
    }

    override fun onPause() {
        chromaViewFactory?.pauseAll()
        super.onPause()
    }

    override fun onResume() {
        super.onResume()
        chromaViewFactory?.resumeAll()
    }
}

private class ChromaVideoViewFactory : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
    private val activeViews = mutableMapOf<Int, ChromaVideoPlatformView>()

    override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
        val values = args as? Map<*, *>
        val video = values?.get("video") as? String ?: "bonking_cat.mp4"
        val loop = values?.get("loop") as? Boolean ?: true
        val platformView = ChromaVideoPlatformView(context, video, loop) {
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
    private val onDispose: () -> Unit
) : PlatformView {
    private val surface = ChromaVideoSurface(context, video, loop)

    override fun getView(): View = surface

    fun pauseForLifecycle() = surface.pauseForLifecycle()

    fun resumeForLifecycle() = surface.resumeForLifecycle()

    override fun dispose() {
        onDispose()
        surface.release()
    }
}
