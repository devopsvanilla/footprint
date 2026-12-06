// Material via SDK by project decision (ADR 0002), despite the 3.47 deprecation.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:footprint_geometry/footprint_geometry.dart';

import '../../features/projects/domain/entities.dart';
import 'generated/app_localizations.dart';

export 'generated/app_localizations.dart';

extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

extension RoomTypeLabel on RoomType {
  String label(AppLocalizations l) => switch (this) {
    RoomType.livingRoom => l.roomTypeLivingRoom,
    RoomType.bedroom => l.roomTypeBedroom,
    RoomType.suite => l.roomTypeSuite,
    RoomType.kitchen => l.roomTypeKitchen,
    RoomType.bathroom => l.roomTypeBathroom,
    RoomType.powderRoom => l.roomTypePowderRoom,
    RoomType.laundry => l.roomTypeLaundry,
    RoomType.balcony => l.roomTypeBalcony,
    RoomType.garage => l.roomTypeGarage,
    RoomType.office => l.roomTypeOffice,
    RoomType.hallway => l.roomTypeHallway,
    RoomType.other => l.roomTypeOther,
  };
}

/// Mensagem para o usuário a partir de uma falha geométrica.
String geometryFailureMessage(AppLocalizations l, GeometryFailure f) =>
    switch (f) {
      TooFewVertices() => l.failureTooFew,
      NonFiniteCoordinate() => l.failureNonFinite,
      SelfIntersecting() => l.failureSelfIntersecting,
      DegenerateArea() => l.failureDegenerate,
      NotClosed() || OrthoRejected() => l.failureGeneric,
    };

/// `dd/mm/aaaa`.
String formatDatePtBr(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/'
    '${d.month.toString().padLeft(2, '0')}/${d.year}';
