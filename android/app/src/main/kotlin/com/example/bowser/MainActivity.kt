package com.example.bowser

import android.content.Context
import android.hardware.input.InputManager
import android.view.InputDevice
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
  private var inputManager: InputManager? = null
  private var inputListener: InputManager.InputDeviceListener? = null

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    val channel = MethodChannel(
      flutterEngine.dartExecutor.binaryMessenger,
      "bowser/hardware_keyboard",
    )
    channel.setMethodCallHandler { call, result ->
      if (call.method == "isConnected") {
        result.success(hasHardwareKeyboard())
      } else {
        result.notImplemented()
      }
    }
    val manager = getSystemService(Context.INPUT_SERVICE) as? InputManager ?: return
    val listener = object : InputManager.InputDeviceListener {
      override fun onInputDeviceAdded(deviceId: Int) = notify(channel)
      override fun onInputDeviceRemoved(deviceId: Int) = notify(channel)
      override fun onInputDeviceChanged(deviceId: Int) = notify(channel)
    }
    manager.registerInputDeviceListener(listener, null)
    inputManager = manager
    inputListener = listener
  }

  override fun onDestroy() {
    inputListener?.let { inputManager?.unregisterInputDeviceListener(it) }
    inputListener = null
    inputManager = null
    super.onDestroy()
  }

  private fun notify(channel: MethodChannel) {
    channel.invokeMethod("onChanged", hasHardwareKeyboard())
  }

  private fun hasHardwareKeyboard(): Boolean {
    val manager = getSystemService(Context.INPUT_SERVICE) as? InputManager ?: return false
    for (id in manager.inputDeviceIds) {
      val device = manager.getInputDevice(id) ?: continue
      if (!device.isVirtual && device.keyboardType == InputDevice.KEYBOARD_TYPE_ALPHABETIC) {
        return true
      }
    }
    return false
  }
}
