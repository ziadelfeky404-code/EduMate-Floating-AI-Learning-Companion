#include "flutter_window.h"

#include <optional>
#include <limits>
#include <string>
#include <utility>

#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>

#include "flutter/generated_plugin_registrant.h"

namespace {

std::wstring Utf8ToWide(const std::string& value) {
  if (value.empty()) return {};
  const int length = MultiByteToWideChar(CP_UTF8, 0, value.data(),
                                         static_cast<int>(value.size()),
                                         nullptr, 0);
  if (length <= 0) return {};
  std::wstring result(length, L'\0');
  MultiByteToWideChar(CP_UTF8, 0, value.data(),
                      static_cast<int>(value.size()), result.data(), length);
  return result;
}

int64_t GetInteger(const flutter::EncodableMap* arguments,
                   const char* key, int64_t fallback) {
  if (!arguments) return fallback;
  const auto item = arguments->find(flutter::EncodableValue(key));
  if (item == arguments->end()) return fallback;
  if (const auto* value = std::get_if<int32_t>(&item->second)) return *value;
  if (const auto* value = std::get_if<int64_t>(&item->second)) return *value;
  return fallback;
}

bool GetBoolean(const flutter::EncodableMap* arguments, const char* key,
                bool fallback) {
  if (!arguments) return fallback;
  const auto item = arguments->find(flutter::EncodableValue(key));
  if (item == arguments->end()) return fallback;
  if (const auto* value = std::get_if<bool>(&item->second)) return *value;
  return fallback;
}

std::string GetString(const flutter::EncodableMap* arguments, const char* key,
                      const std::string& fallback) {
  if (!arguments) return fallback;
  const auto item = arguments->find(flutter::EncodableValue(key));
  if (item == arguments->end()) return fallback;
  if (const auto* value = std::get_if<std::string>(&item->second)) return *value;
  return fallback;
}

COLORREF ToColorRef(int64_t argb) {
  return RGB((argb >> 16) & 0xFF, (argb >> 8) & 0xFF, argb & 0xFF);
}

}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  SetChildContent(flutter_controller_->view()->GetNativeWindow());
  mascot_overlay_ = std::make_unique<MascotOverlayWindow>(GetHandle());
  overlay_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(),
          "com.edumate.app/overlay",
          &flutter::StandardMethodCodec::GetInstance());
  overlay_channel_->SetMethodCallHandler(
      [this](const auto& call, auto result) {
        const auto method = call.method_name();
        if (method == "hasOverlayPermission" ||
            method == "requestOverlayPermission") {
          result->Success(flutter::EncodableValue(true));
        } else if (method == "startOverlay" || method == "showOverlay") {
          const auto* arguments =
              std::get_if<flutter::EncodableMap>(call.arguments());
          const std::string fallback_name = "Mishmish";
          const auto mascot_name =
              Utf8ToWide(GetString(arguments, "mascotName", fallback_name));
          const auto mascot_color =
              ToColorRef(GetInteger(arguments, "mascotColor", 0xFF1687D9));
          const auto captions_enabled =
              GetBoolean(arguments, "captionsEnabled", true);
          const auto is_arabic = GetBoolean(arguments, "isArabic", true);
          const auto animate = GetBoolean(arguments, "animate", true);
          const auto speech = Utf8ToWide(GetString(arguments, "speech", ""));
          const auto state = GetString(arguments, "state", "idle");
          result->Success(flutter::EncodableValue(mascot_overlay_->Show(
              mascot_name, mascot_color, captions_enabled, is_arabic,
              animate, speech, state)));
        } else if (method == "stopOverlay" || method == "hideOverlay") {
          mascot_overlay_->Hide();
          result->Success();
        } else if (method == "isOverlayVisible") {
          result->Success(
              flutter::EncodableValue(mascot_overlay_->IsVisible()));
        } else if (method == "updateCharacter") {
          const auto* arguments =
              std::get_if<flutter::EncodableMap>(call.arguments());
          const bool is_arabic = GetBoolean(arguments, "isArabic", true);
          const std::string fallback_name = "Mishmish";
          mascot_overlay_->UpdateCharacter(
              Utf8ToWide(GetString(arguments, "mascotName", fallback_name)),
              ToColorRef(GetInteger(arguments, "mascotColor", 0xFF1687D9)),
              GetBoolean(arguments, "captionsEnabled", true),
              is_arabic,
              GetBoolean(arguments, "animate", true),
              Utf8ToWide(GetString(arguments, "speech", "")),
              GetString(arguments, "state", "idle"));
          result->Success();
        } else if (method == "setOverlayPosition") {
          const auto* arguments =
              std::get_if<flutter::EncodableMap>(call.arguments());
          if (!arguments) {
            result->Error("INVALID_POSITION", "x and y are required.");
            return;
          }
          const auto x_it = arguments->find(flutter::EncodableValue("x"));
          const auto y_it = arguments->find(flutter::EncodableValue("y"));
          if (x_it == arguments->end() || y_it == arguments->end()) {
            result->Error("INVALID_POSITION", "x and y are required.");
            return;
          }
          const auto as_int = [](const flutter::EncodableValue& value,
                                 int* result) {
            if (const auto* v = std::get_if<int32_t>(&value)) {
              *result = *v;
              return true;
            }
            if (const auto* v = std::get_if<int64_t>(&value)) {
              if (*v < std::numeric_limits<int>::min() ||
                  *v > std::numeric_limits<int>::max()) {
                return false;
              }
              *result = static_cast<int>(*v);
              return true;
            }
            return false;
          };
          int x = 0;
          int y = 0;
          if (!as_int(x_it->second, &x) || !as_int(y_it->second, &y)) {
            result->Error("INVALID_POSITION", "x and y must be valid integers.");
            return;
          }
          if (!mascot_overlay_->SetPosition(x, y)) {
            result->Error("POSITION_FAILED", "Could not move the mascot window.");
            return;
          }
          result->Success();
        } else {
          result->NotImplemented();
        }
      });
  mascot_overlay_->SetVisibilityChangedCallback([this](bool visible) {
    if (overlay_channel_) {
      overlay_channel_->InvokeMethod(
          "overlayVisibilityChanged",
          std::make_unique<flutter::EncodableValue>(visible));
    }
  });

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
