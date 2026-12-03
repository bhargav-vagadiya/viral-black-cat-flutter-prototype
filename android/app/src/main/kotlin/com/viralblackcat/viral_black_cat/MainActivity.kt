package com.viralblackcat.viral_black_cat

import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory
import android.content.Context
import android.view.View

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngine.platformViewsController.registry.registerViewFactory(
            "viral_black_cat/chroma_video",
            ChromaVideoViewFactory()
        )
    }
}

class ChromaVideoViewFactory : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
    override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
        val values = args as? Map<*, *>
        val video = values?.get("video") as? String ?: "bonking_cat.mp4"
        val loop = values?.get("loop") as? Boolean ?: true
        return ChromaVideoPlatformView(context, video, loop)
    }
}

class ChromaVideoPlatformView(
    context: Context,
    video: String,
    loop: Boolean
) : PlatformView {
    private val view = ChromaVideoSurface(context, video, loop)
    override fun getView(): View = view
    override fun dispose() = view.release()
}
