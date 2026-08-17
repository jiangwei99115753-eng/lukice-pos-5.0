class AppUpdateEntity {
  final bool updateAvailable;
  final bool forceUpdate;
  final String versionName;
  final int versionCode;
  final String releaseNotes;
  final String driveFileId;
  final String downloadUrl;
  final int fileSize;
  final String sha256;
  final String channel;
  final String artifactType;

  const AppUpdateEntity({
    required this.updateAvailable,
    required this.forceUpdate,
    required this.versionName,
    required this.versionCode,
    required this.releaseNotes,
    required this.driveFileId,
    required this.downloadUrl,
    required this.fileSize,
    required this.sha256,
    this.channel = '',
    this.artifactType = '',
  });

  bool get isZip => artifactType == 'zip' || channel == 'linux' || channel == 'win';
  bool get isApk => !isZip;

  factory AppUpdateEntity.fromJson(Map<String, dynamic> json) {
    final channel = (json['channel'] as String?)?.trim() ?? '';
    final artifactType = (json['artifactType'] as String?)?.trim() ?? '';
    return AppUpdateEntity(
      updateAvailable: json['updateAvailable'] == true,
      forceUpdate: json['forceUpdate'] == true,
      versionName: (json['versionName'] as String?)?.trim() ?? '',
      versionCode: _asInt(json['versionCode']),
      releaseNotes: (json['releaseNotes'] as String?)?.trim() ?? '',
      driveFileId: (json['driveFileId'] as String?)?.trim() ?? '',
      downloadUrl: (json['downloadUrl'] as String?)?.trim() ?? '',
      fileSize: _asInt(json['fileSize']),
      sha256: (json['sha256'] as String?)?.trim().toLowerCase() ?? '',
      channel: channel,
      artifactType: artifactType.isNotEmpty
          ? artifactType
          : (channel == 'linux' || channel == 'win' ? 'zip' : 'apk'),
    );
  }

  static int _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse('$value') ?? 0;
  }
}
