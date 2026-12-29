#include "Bindings.hpp"

#include "../console/Exchange.hpp"
#include "Probe.hpp"

#include <RED4ext/RED4ext.hpp>

#include <atomic>
#include <utility>

namespace CETTerm::RED {
namespace {

std::atomic<Console::Exchange*> exchange{nullptr};

void BeginSession(RED4ext::IScriptable*, RED4ext::CStackFrame* frame, void* result,
                  const RED4ext::rtti::IType*)
{
    frame->Step();
    const auto session = exchange.load()->BeginSession();
    if (result) {
        *static_cast<Console::SessionId*>(result) = session;
    }
    // [Temporary] Replaces the future native terminal producer and consumer.
    Probe::Drain(*exchange.load());
    if (session != 0) {
        Probe::Submit(*exchange.load());
    }
}

void EndSession(RED4ext::IScriptable*, RED4ext::CStackFrame* frame, void*,
                const RED4ext::rtti::IType*)
{
    Console::SessionId session{};
    RED4ext::GetParameter(frame, &session);
    frame->Step();
    exchange.load()->EndSession(session);
    // [Temporary]
    Probe::Drain(*exchange.load());
}

void TakeRequest(RED4ext::IScriptable*, RED4ext::CStackFrame* frame, void* result,
                 const RED4ext::rtti::IType*)
{
    Console::SessionId session{};
    Console::RequestId* id = nullptr;
    RED4ext::CString* source = nullptr;
    RED4ext::GetParameter(frame, &session);
    RED4ext::GetParameter(frame, &id);
    RED4ext::GetParameter(frame, &source);
    frame->Step();

    if (result) {
        *static_cast<bool*>(result) = false;
    }
    if (!result || !id || !source) {
        return;
    }
    *id = 0;
    *source = RED4ext::CString{};
    if (auto request = exchange.load()->TryTakeRequest(session)) {
        *id = request->id;
        *source = RED4ext::CString(request->source);
        *static_cast<bool*>(result) = true;
    }
}

void Complete(RED4ext::IScriptable*, RED4ext::CStackFrame* frame, void* result,
               const RED4ext::rtti::IType*)
{
    Console::SessionId session{};
    Console::RequestId id{};
    std::int32_t status{};
    RED4ext::CString output, values, error;
    RED4ext::GetParameter(frame, &session);
    RED4ext::GetParameter(frame, &id);
    RED4ext::GetParameter(frame, &status);
    RED4ext::GetParameter(frame, &output);
    RED4ext::GetParameter(frame, &values);
    RED4ext::GetParameter(frame, &error);
    frame->Step();

    bool accepted = false;
    if (status >= static_cast<std::int32_t>(Console::ResultStatus::Success) &&
        status <= static_cast<std::int32_t>(Console::ResultStatus::RuntimeError)) {
        accepted = exchange.load()->Complete(
            session, {id, static_cast<Console::ResultStatus>(status),
                      std::string(output.c_str(), output.Length()),
                      std::string(values.c_str(), values.Length()),
                      std::string(error.c_str(), error.Length())});
    }
    if (result) {
        *static_cast<bool*>(result) = accepted;
    }
    // [Temporary] No queue lock is held during diagnostics.
    Probe::Drain(*exchange.load());
}

void RegisterTypes()
{
}

void PostRegisterTypes()
{
    auto* rtti = RED4ext::CRTTISystem::Get();
    auto* begin = RED4ext::CGlobalFunction::Create(
        "CETTermBeginSession", "CETTermBeginSession", &BeginSession);
    auto* end = RED4ext::CGlobalFunction::Create(
        "CETTermEndSession", "CETTermEndSession", &EndSession);
    auto* take = RED4ext::CGlobalFunction::Create(
        "CETTermTakeRequest", "CETTermTakeRequest", &TakeRequest);
    auto* complete = RED4ext::CGlobalFunction::Create(
        "CETTermComplete", "CETTermComplete", &Complete);

    // Do not publish a partial signature to CET.
    if (!begin || !end || !take || !complete ||
        !begin->SetReturnType("Int32") ||
        !end->AddParam("Int32", "session") ||
        !take->SetReturnType("Bool") ||
        !take->AddParam("Int32", "session") ||
        !take->AddParam("Int32", "id", true) ||
        !take->AddParam("String", "source", true) ||
        !complete->SetReturnType("Bool") ||
        !complete->AddParam("Int32", "session") ||
        !complete->AddParam("Int32", "id") ||
        !complete->AddParam("Int32", "status") ||
        !complete->AddParam("String", "output") ||
        !complete->AddParam("String", "values") ||
        !complete->AddParam("String", "error")) {
        return;
    }
    rtti->RegisterFunction(begin);
    rtti->RegisterFunction(end);
    rtti->RegisterFunction(take);
    rtti->RegisterFunction(complete);
}

} // namespace

bool Register(Console::Exchange& target)
{
    auto* rtti = RED4ext::CRTTISystem::Get();
    Console::Exchange* expected = nullptr;
    if (!rtti || !exchange.compare_exchange_strong(expected, &target)) {
        return false;
    }
    rtti->AddRegisterCallback(&RegisterTypes);
    rtti->AddPostRegisterCallback(&PostRegisterTypes);
    return true;
}

} // namespace CETTerm::RED
