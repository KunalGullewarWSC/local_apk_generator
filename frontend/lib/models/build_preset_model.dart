class BuildPresetModel {
  final int id;
  final int clientId;
  final String name;
  final String buildMode;
  final String? buildFlavour;
  final String? entryPoint;
  final String? buildName;
  final String? buildNumber;
  final bool splitPerAbi;

  const BuildPresetModel({
    required this.id,
    required this.clientId,
    required this.name,
    required this.buildMode,
    this.buildFlavour,
    this.entryPoint,
    this.buildName,
    this.buildNumber,
    this.splitPerAbi = false,
  });

  factory BuildPresetModel.fromJson(Map<String, dynamic> json) {
    return BuildPresetModel(
      id: json['id'] as int,
      clientId: json['client_id'] as int,
      name: json['name'] as String,
      buildMode: json['build_mode'] as String? ?? 'release',
      buildFlavour: json['build_flavour'] as String?,
      entryPoint: json['entry_point'] as String?,
      buildName: json['build_name'] as String?,
      buildNumber: json['build_number'] as String?,
      splitPerAbi: json['split_per_abi'] as bool? ?? false,
    );
  }
}
