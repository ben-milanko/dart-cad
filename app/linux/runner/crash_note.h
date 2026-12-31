#ifndef DARTCAD_LINUX_CRASH_NOTE_H_
#define DARTCAD_LINUX_CRASH_NOTE_H_

namespace crash_note {
bool Install(const char* path, const char* header);
void RefreshModules();
}  // namespace crash_note

#endif
