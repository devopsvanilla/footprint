/// Abstração de sensores do FootPrint: interfaces, simulador e replay.
///
/// Dart puro. A implementação real (ARCore/ARKit/GNSS) fica em
/// `footprint_sensors_native`, atrás destas interfaces.
library;

export 'src/pose.dart';
export 'src/replay_pose_source.dart';
export 'src/simulated_walk.dart';
