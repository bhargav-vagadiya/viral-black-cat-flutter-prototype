class ImpactWindow {
  const ImpactWindow({required this.startSeconds, required this.perfectStartSeconds, required this.perfectEndSeconds, required this.endSeconds});
  final double startSeconds, perfectStartSeconds, perfectEndSeconds, endSeconds;
  bool get isValid => startSeconds >= 0 && perfectStartSeconds >= startSeconds && perfectEndSeconds >= perfectStartSeconds && endSeconds > perfectEndSeconds;
  Map<String, double> toJson() => {'start': startSeconds, 'perfectStart': perfectStartSeconds, 'perfectEnd': perfectEndSeconds, 'end': endSeconds};
  factory ImpactWindow.fromJson(Map<String, dynamic> json) => ImpactWindow(
    startSeconds: (json['start'] as num).toDouble(),
    perfectStartSeconds: (json['perfectStart'] as num).toDouble(),
    perfectEndSeconds: (json['perfectEnd'] as num).toDouble(),
    endSeconds: (json['end'] as num).toDouble(),
  );
}