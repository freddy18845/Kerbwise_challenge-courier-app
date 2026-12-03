enum SubmitStatus {
  sent, // the office has it
  queued, // saved on the phone, will send when there is signal
  refused, // courier must fix something, or the office must look
  duplicate, // second tap, or already recorded: ignored
}