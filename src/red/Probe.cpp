#include "Probe.hpp"

#include "../console/Exchange.hpp"

#include <RED4ext/Api/v1/Logger.hpp>

namespace CETTerm::RED::Probe {
namespace {

RED4ext::v1::PluginHandle pluginHandle{};
const RED4ext::v1::Logger* logger = nullptr;

constexpr auto source = R"(local number = 40
print("CETTerm RTTI", type(Game))
return number + 2, "first\n    second", nil)";

} // namespace

void Configure(RED4ext::v1::PluginHandle handle, const RED4ext::v1::Logger& sink)
{
    pluginHandle = handle;
    logger = &sink;
}

void Submit(Console::Exchange& exchange)
{
    if (auto id = exchange.Submit(source)) {
        logger->InfoF(pluginHandle, "[Temporary] Queued RTTI probe; id=%d", *id);
    }
}

void Drain(Console::Exchange& exchange)
{
    while (auto result = exchange.TryTakeResult()) {
        const auto passed = result->status == Console::ResultStatus::Success &&
                            result->output == "CETTerm RTTI\tuserdata\n" &&
                            result->values == "42\tfirst\n    second\tnil" && result->error.empty();
        const auto outcome = passed ? "PASS" :
                             result->status == Console::ResultStatus::Cancelled ? "CANCELLED" : "FAIL";
        logger->InfoF(pluginHandle,
                      "[Temporary] RTTI round trip: %s; id=%d; status=%d; "
                      "output=[%s]; values=[%s]; error=[%s]",
                      outcome, result->id,
                      static_cast<std::int32_t>(result->status), result->output.c_str(),
                      result->values.c_str(), result->error.c_str());
    }
}

} // namespace CETTerm::RED::Probe
