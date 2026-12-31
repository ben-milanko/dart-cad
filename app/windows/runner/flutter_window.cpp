#include "flutter_window.h"

#include <flutter/standard_method_codec.h>

#include <appmodel.h>
#include <atomic>
#include <optional>
#include <utility>
#include <variant>

#include "crash_note.h"

#include "flutter/generated_plugin_registrant.h"
#include "opened_files.h"
#include "utils.h"

namespace {
const flutter::EncodableValue* Lookup(const flutter::EncodableMap& map,
                                      const char* key) {
  auto it = map.find(flutter::EncodableValue(key));
  return it == map.end() ? nullptr : &it->second;
}

std::wstring Utf16FromUtf8(const std::string& utf8) {
  if (utf8.empty()) return std::wstring();
  int len = ::MultiByteToWideChar(CP_UTF8, 0, utf8.data(),
                                  static_cast<int>(utf8.size()), nullptr, 0);
  if (len <= 0) return std::wstring();
  std::wstring utf16(static_cast<size_t>(len), L'\0');
  ::MultiByteToWideChar(CP_UTF8, 0, utf8.data(), static_cast<int>(utf8.size()),
                        utf16.data(), len);
  return utf16;
}

std::optional<int64_t> Integer(const flutter::EncodableValue& value) {
  if (const auto* number = std::get_if<int64_t>(&value)) return *number;
  if (const auto* number = std::get_if<int32_t>(&value)) return *number;
  return std::nullopt;
}

// A worker owns a reference until the query finishes. Closing the engine
// never waits for the Event Log service or posts a reply to a dead messenger.
struct CrashEventQuery {
  int64_t since = 0;
  int64_t until = 0;
  bool started = false;  // Only accessed on the platform thread.
  std::vector<std::wstring> fields;
  std::atomic<bool> ready{false};

  static void CALLBACK Run(PTP_CALLBACK_INSTANCE, void* parameter) {
    std::unique_ptr<std::shared_ptr<CrashEventQuery>> owner(
        static_cast<std::shared_ptr<CrashEventQuery>*>(parameter));
    auto& query = **owner;
    try {
      query.fields = crash_note::FindEvent(query.since, query.until);
    } catch (...) {
      // Missing event data is not an application error.
    }
    query.ready.store(true);
  }
};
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
  crash_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(), "dartcad/crash_note",
          &flutter::StandardMethodCodec::GetInstance());
  crash_channel_->SetMethodCallHandler(
      [event = std::make_shared<CrashEventQuery>()](
          const flutter::MethodCall<flutter::EncodableValue>& call,
          std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
              result) {
        const auto* args = call.arguments()
            ? std::get_if<flutter::EncodableMap>(call.arguments()) : nullptr;
        try {
          if (call.method_name() == "system") {
            UINT32 length = 0;
            const bool packaged =
                GetCurrentPackageFullName(&length, nullptr) == ERROR_INSUFFICIENT_BUFFER;
            using Value = flutter::EncodableValue;
            result->Success(Value(flutter::EncodableMap{
                {Value("system"), Value(crash_note::SystemLines())},
                {Value("source"), Value(packaged ? "Microsoft Store" : "Direct download")},
            }));
            return;
          }
          if (call.method_name() == "install" && args) {
            const auto* value = Lookup(*args, "header");
            const auto* header = value ? std::get_if<std::string>(value) : nullptr;
            const auto* path_value = Lookup(*args, "path");
            const auto* path = path_value ? std::get_if<std::string>(path_value) : nullptr;
            result->Success(flutter::EncodableValue(header && path &&
                crash_note::Install(Utf16FromUtf8(*path), *header)));
            return;
          }
          // The event service can block. Poll a worker so replies and channel
          // teardown stay on the platform thread, even during shutdown.
          if (call.method_name() == "event") {
            if (args && !event->started) {
              const auto* start = Lookup(*args, "since");
              const auto* end = Lookup(*args, "until");
              if (start && end) {
                event->started = true;
                event->since = Integer(*start).value_or(0);
                event->until = Integer(*end).value_or(0);
                auto* owner = new std::shared_ptr<CrashEventQuery>(event);
                if (!TrySubmitThreadpoolCallback(CrashEventQuery::Run, owner,
                                                  nullptr)) {
                  delete owner;
                  event->ready.store(true);
                }
              }
            }
            if (event->ready.load()) {
              flutter::EncodableList values;
              for (const auto& field : event->fields) {
                values.emplace_back(Utf8FromUtf16(field.c_str()));
              }
              result->Success(flutter::EncodableValue(std::move(values)));
            } else {
              result->Success();
            }
            return;
          }
          result->NotImplemented();
        } catch (...) {
          result->Error("unavailable");
        }
      });
  open_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(), "dartcad/open",
          &flutter::StandardMethodCodec::GetInstance());
  open_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                 result) {
        if (call.method_name() != "ready") {
          result->NotImplemented();
          return;
        }
        result->Success();
        dart_ready_ = true;
        SendOpenedFiles();
      });
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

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
  crash_channel_ = nullptr;
  open_channel_ = nullptr;
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

void FlutterWindow::SendOpenedFiles() {
  if (!dart_ready_ || !open_channel_ || opened_.empty()) {
    return;
  }
  flutter::EncodableList paths;
  for (const auto& path : std::exchange(opened_, {})) {
    paths.push_back(flutter::EncodableValue(path));
  }
  open_channel_->InvokeMethod(
      "open", std::make_unique<flutter::EncodableValue>(std::move(paths)));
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
    case WM_COPYDATA: {
      auto files =
          ReadOpenedFiles(*reinterpret_cast<const COPYDATASTRUCT*>(lparam));
      if (!files) {
        break;
      }
      opened_.insert(opened_.end(), files->begin(), files->end());
      SendOpenedFiles();
      if (::IsIconic(hwnd)) {
        ::ShowWindow(hwnd, SW_RESTORE);
      }
      ::SetForegroundWindow(hwnd);
      return TRUE;
    }
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
