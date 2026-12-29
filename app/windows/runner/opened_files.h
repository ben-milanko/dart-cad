#ifndef RUNNER_OPENED_FILES_H_
#define RUNNER_OPENED_FILES_H_

#include <windows.h>

#include <optional>
#include <string>
#include <vector>

// Gives |arguments| to the DartCAD that is running already and brings it to
// the front. False when there is none, and this one is to run.
bool HandToRunningApp(const std::vector<std::string>& arguments);

// The files in a WM_COPYDATA message that HandToRunningApp sent, or nullopt
// for a message of anyone else.
std::optional<std::vector<std::string>> ReadOpenedFiles(
    const COPYDATASTRUCT& data);

#endif  // RUNNER_OPENED_FILES_H_
