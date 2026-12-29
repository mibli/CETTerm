#include "console/Exchange.hpp"
#include "red/Bindings.hpp"
#include "red/Probe.hpp"

#include <RED4ext/RED4ext.hpp>

namespace {

// Registered callbacks live for the process; do not destroy under the loader lock.
CETTerm::Console::Exchange& Exchange()
{
    static auto* exchange = new CETTerm::Console::Exchange;
    return *exchange;
}

} // namespace

RED4EXT_C_EXPORT std::uint32_t RED4EXT_CALL Supports()
{
    return RED4EXT_API_VERSION_1;
}

RED4EXT_C_EXPORT void RED4EXT_CALL Query(RED4ext::v1::PluginInfo* info)
{
    info->name = L"CETTerm";
    info->author = L"mibli";
    // [Temporary] Loader metadata only; release versioning is not established.
    info->version = RED4EXT_V1_SEMVER(0, 0, 0);
    info->runtime = RED4EXT_V1_RUNTIME_VERSION_2_51;
    info->sdk = RED4EXT_V1_SDK_VERSION_CURRENT;
}

RED4EXT_C_EXPORT bool RED4EXT_CALL Main(RED4ext::v1::PluginHandle handle,
                                       RED4ext::v1::EMainReason reason,
                                       const RED4ext::v1::Sdk* sdk)
{
    if (reason == RED4ext::v1::EMainReason::Unload) {
        Exchange().Stop();
        return true;
    }

    CETTerm::RED::Probe::Configure(handle, *sdk->logger);
    if (!CETTerm::RED::Register(Exchange())) {
        sdk->logger->Error(handle, "Could not register CETTerm RTTI callbacks.");
        return false;
    }
    sdk->logger->Info(handle, "[Temporary] CETTerm RTTI probe loaded.");
    return true;
}
