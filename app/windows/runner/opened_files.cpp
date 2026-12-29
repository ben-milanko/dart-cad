#include "opened_files.h"

#include "win32_window.h"

namespace {

// Held by the app that is running. The installer looks for it too
// (app/windows/installer/dartcad.iss).
constexpr const wchar_t kRunningMutex[] = L"Local\\DartCAD.Running";

// Marks the messages of this file ("DCAD").
constexpr ULONG_PTR kOpenFiles = 0x44434144;

}  // namespace

bool HandToRunningApp(const std::vector<std::string>& arguments) {
  // Kept until the process ends.
  HANDLE mutex = ::CreateMutexW(nullptr, FALSE, kRunningMutex);
  if (!mutex) {
    return false;
  }

  std::string files;
  for (const auto& argument : arguments) {
    if (!argument.empty() && argument[0] != '-') {
      files += argument;
      files += '\0';
    }
  }

  // The other one may still be making its window, or be closing.
  for (int tries = 0; tries < 100; tries++) {
    DWORD wait = ::WaitForSingleObject(mutex, 100);
    if (wait == WAIT_OBJECT_0 || wait == WAIT_ABANDONED) {
      return false;
    }
    HWND window = ::FindWindowW(Win32Window::kClassName, nullptr);
    if (!window) {
      continue;
    }
    DWORD process = 0;
    ::GetWindowThreadProcessId(window, &process);
    ::AllowSetForegroundWindow(process);
    COPYDATASTRUCT data{};
    data.dwData = kOpenFiles;
    data.cbData = static_cast<DWORD>(files.size());
    data.lpData = files.empty() ? nullptr : files.data();
    DWORD_PTR taken = 0;
    // A long time, because it may be busy with a large drawing.
    if (::SendMessageTimeoutW(window, WM_COPYDATA, 0,
                              reinterpret_cast<LPARAM>(&data), SMTO_NORMAL,
                              30000, &taken) &&
        taken) {
      return true;
    }
    // It can't be reached, for example because it runs as administrator.
    return false;
  }
  return false;
}

std::optional<std::vector<std::string>> ReadOpenedFiles(
    const COPYDATASTRUCT& data) {
  if (data.dwData != kOpenFiles) {
    return std::nullopt;
  }
  std::vector<std::string> files;
  std::string all(static_cast<const char*>(data.lpData),
                  data.lpData ? data.cbData : 0);
  for (size_t start = 0; start < all.size();) {
    size_t end = all.find('\0', start);
    if (end == std::string::npos) {
      end = all.size();
    }
    if (end > start) {
      files.push_back(all.substr(start, end - start));
    }
    start = end + 1;
  }
  return files;
}
