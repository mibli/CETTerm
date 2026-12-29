#pragma once

#include "../console/Command.hpp"

#include <RED4ext/Api/v1/PluginHandle.hpp>

namespace RED4ext::v1 {
struct Logger;
}

namespace CETTerm::Console {
class Exchange;
}

namespace CETTerm::RED::Probe {

// [Temporary] Native test producer/consumer, not part of the eventual terminal.
// These diagnostics are issued only from the verified RTTI callback context.
void Configure(RED4ext::v1::PluginHandle handle, const RED4ext::v1::Logger& logger);
void Submit(Console::Exchange& exchange);
void Drain(Console::Exchange& exchange);

} // namespace CETTerm::RED::Probe
