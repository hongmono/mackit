import Foundation
import MacKitCore

var failures = 0

func expect(_ name: String, _ ok: Bool, _ detail: @autoclosure () -> String = "") {
    if !ok { failures += 1 }
    print("\(ok ? "PASS" : "FAIL") \(name)\(ok ? "" : ": \(detail())")")
}

let args = CommandLine.arguments
if args.count >= 2, args[1] == "replay" {
    exit(runReplayCommand(Array(args.dropFirst(2))))
}

runRecognizerChecks()
runKeyMappingChecks()
runKeyRemapChecks()
runTuningChecks()
runPipelineChecks()
runRulesAndSettingsChecks()
runTraceChecks()

print(failures == 0 ? "ALL PASS" : "\(failures) FAILED")
exit(failures == 0 ? 0 : 1)
