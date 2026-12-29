#pragma once

namespace CETTerm::Console {
class Exchange;
}

namespace CETTerm::RED {

// Register at RED4ext load, before script initialization. The exchange must
// remain alive until process exit; registered RTTI callbacks retain its address.
// The caller owns shutdown (Exchange::Stop). No CET VM access from native code.
[[nodiscard]] bool Register(Console::Exchange& exchange);

} // namespace CETTerm::RED
