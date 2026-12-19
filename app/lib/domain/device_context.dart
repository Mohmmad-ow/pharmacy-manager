/// Who and where: every row records the pharmacy and device that created it
/// (sync-ready rule 2). Time is stored as UTC milliseconds (rule 9).
class DeviceContext {
  DeviceContext({
    required this.pharmacyId,
    required this.deviceId,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final String pharmacyId;
  final String deviceId;
  final DateTime Function() _clock;

  /// Current time as UTC milliseconds since the epoch.
  int nowMillis() => _clock().toUtc().millisecondsSinceEpoch;
}
