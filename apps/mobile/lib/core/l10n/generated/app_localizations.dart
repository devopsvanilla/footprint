import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('pt')];

  /// No description provided for @appTitle.
  ///
  /// In pt, this message translates to:
  /// **'FootPrint'**
  String get appTitle;

  /// No description provided for @commonCancel.
  ///
  /// In pt, this message translates to:
  /// **'Cancelar'**
  String get commonCancel;

  /// No description provided for @commonDelete.
  ///
  /// In pt, this message translates to:
  /// **'Excluir'**
  String get commonDelete;

  /// No description provided for @commonSave.
  ///
  /// In pt, this message translates to:
  /// **'Salvar'**
  String get commonSave;

  /// No description provided for @commonBack.
  ///
  /// In pt, this message translates to:
  /// **'Voltar'**
  String get commonBack;

  /// No description provided for @commonRetry.
  ///
  /// In pt, this message translates to:
  /// **'Tentar de novo'**
  String get commonRetry;

  /// No description provided for @commonLoadError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível carregar os dados.'**
  String get commonLoadError;

  /// No description provided for @commonNotFound.
  ///
  /// In pt, this message translates to:
  /// **'Item não encontrado.'**
  String get commonNotFound;

  /// No description provided for @legalDisclaimer.
  ///
  /// In pt, this message translates to:
  /// **'Medição aproximada. Não substitui levantamento técnico com responsável habilitado (ART/RRT).'**
  String get legalDisclaimer;

  /// No description provided for @projectsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Imóveis'**
  String get projectsTitle;

  /// No description provided for @projectsEmpty.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum imóvel ainda.\nToque em \"Novo imóvel\" para começar.'**
  String get projectsEmpty;

  /// No description provided for @projectsNew.
  ///
  /// In pt, this message translates to:
  /// **'Novo imóvel'**
  String get projectsNew;

  /// No description provided for @projectsNameLabel.
  ///
  /// In pt, this message translates to:
  /// **'Nome do imóvel'**
  String get projectsNameLabel;

  /// No description provided for @projectsNameHint.
  ///
  /// In pt, this message translates to:
  /// **'Ex.: Apto 302 — Rua das Flores'**
  String get projectsNameHint;

  /// No description provided for @projectsNameRequired.
  ///
  /// In pt, this message translates to:
  /// **'Informe um nome.'**
  String get projectsNameRequired;

  /// No description provided for @projectsAddressLabel.
  ///
  /// In pt, this message translates to:
  /// **'Endereço (opcional)'**
  String get projectsAddressLabel;

  /// No description provided for @projectsCreate.
  ///
  /// In pt, this message translates to:
  /// **'Criar'**
  String get projectsCreate;

  /// No description provided for @projectsDeleteTitle.
  ///
  /// In pt, this message translates to:
  /// **'Excluir imóvel?'**
  String get projectsDeleteTitle;

  /// No description provided for @projectsDeleteBody.
  ///
  /// In pt, this message translates to:
  /// **'O imóvel \"{name}\" e todos os cômodos serão apagados deste aparelho.'**
  String projectsDeleteBody(String name);

  /// No description provided for @projectsCreatedOn.
  ///
  /// In pt, this message translates to:
  /// **'Criado em {date}'**
  String projectsCreatedOn(String date);

  /// No description provided for @propertyTotalArea.
  ///
  /// In pt, this message translates to:
  /// **'Área interna total'**
  String get propertyTotalArea;

  /// No description provided for @propertyRoomCount.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =0{Nenhum cômodo} =1{1 cômodo} other{{count} cômodos}}'**
  String propertyRoomCount(int count);

  /// No description provided for @propertyNoRooms.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum cômodo ainda.\nToque em \"Novo cômodo\" para medir o primeiro.'**
  String get propertyNoRooms;

  /// No description provided for @propertyNewRoom.
  ///
  /// In pt, this message translates to:
  /// **'Novo cômodo'**
  String get propertyNewRoom;

  /// No description provided for @propertyRoomSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'{type} · {area} · perímetro {perimeter} m'**
  String propertyRoomSubtitle(String type, String area, String perimeter);

  /// No description provided for @propertyDeleteRoomTitle.
  ///
  /// In pt, this message translates to:
  /// **'Excluir cômodo?'**
  String get propertyDeleteRoomTitle;

  /// No description provided for @propertyDeleteRoomBody.
  ///
  /// In pt, this message translates to:
  /// **'O cômodo \"{name}\" será apagado.'**
  String propertyDeleteRoomBody(String name);

  /// No description provided for @captureChooseTitle.
  ///
  /// In pt, this message translates to:
  /// **'Como medir o cômodo?'**
  String get captureChooseTitle;

  /// No description provided for @captureManualTitle.
  ///
  /// In pt, this message translates to:
  /// **'Desenhar na grade'**
  String get captureManualTitle;

  /// No description provided for @captureManualBody.
  ///
  /// In pt, this message translates to:
  /// **'Toque nos cantos sobre uma grade em metros. Bom para copiar uma planta ou croqui.'**
  String get captureManualBody;

  /// No description provided for @captureTapeTitle.
  ///
  /// In pt, this message translates to:
  /// **'Medir com trena'**
  String get captureTapeTitle;

  /// No description provided for @captureTapeBody.
  ///
  /// In pt, this message translates to:
  /// **'Digite o comprimento de cada parede e para que lado vira em cada canto. O mais preciso hoje.'**
  String get captureTapeBody;

  /// No description provided for @captureWalkTitle.
  ///
  /// In pt, this message translates to:
  /// **'Simular caminhada'**
  String get captureWalkTitle;

  /// No description provided for @captureWalkBody.
  ///
  /// In pt, this message translates to:
  /// **'Gera uma caminhada com ruído e drift de sensor para testar o processamento sem andar.'**
  String get captureWalkBody;

  /// No description provided for @captureArTitle.
  ///
  /// In pt, this message translates to:
  /// **'Caminhar com AR'**
  String get captureArTitle;

  /// No description provided for @captureArBody.
  ///
  /// In pt, this message translates to:
  /// **'Marcar os cantos andando pelo cômodo com a câmera (ARCore/ARKit). Em breve.'**
  String get captureArBody;

  /// No description provided for @manualTitle.
  ///
  /// In pt, this message translates to:
  /// **'Desenhar na grade'**
  String get manualTitle;

  /// No description provided for @manualHint.
  ///
  /// In pt, this message translates to:
  /// **'Toque para marcar cada canto. Toque no primeiro canto para fechar.'**
  String get manualHint;

  /// No description provided for @manualSnap.
  ///
  /// In pt, this message translates to:
  /// **'Encaixe'**
  String get manualSnap;

  /// No description provided for @manualUndo.
  ///
  /// In pt, this message translates to:
  /// **'Desfazer'**
  String get manualUndo;

  /// No description provided for @manualClear.
  ///
  /// In pt, this message translates to:
  /// **'Limpar'**
  String get manualClear;

  /// No description provided for @manualFinish.
  ///
  /// In pt, this message translates to:
  /// **'Concluir'**
  String get manualFinish;

  /// No description provided for @manualPointCount.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =0{Nenhum canto} =1{1 canto} other{{count} cantos}}'**
  String manualPointCount(int count);

  /// No description provided for @tapeTitle.
  ///
  /// In pt, this message translates to:
  /// **'Medir com trena'**
  String get tapeTitle;

  /// No description provided for @tapeHint.
  ///
  /// In pt, this message translates to:
  /// **'Comece num canto. Meça cada parede no sentido da caminhada e diga para que lado vira no canto seguinte. A última parede deve chegar ao canto inicial.'**
  String get tapeHint;

  /// No description provided for @tapeWallLabel.
  ///
  /// In pt, this message translates to:
  /// **'Parede {index} (m)'**
  String tapeWallLabel(int index);

  /// No description provided for @tapeTurnLeft.
  ///
  /// In pt, this message translates to:
  /// **'Esquerda'**
  String get tapeTurnLeft;

  /// No description provided for @tapeTurnRight.
  ///
  /// In pt, this message translates to:
  /// **'Direita'**
  String get tapeTurnRight;

  /// No description provided for @tapeAngleLabel.
  ///
  /// In pt, this message translates to:
  /// **'Ângulo (°)'**
  String get tapeAngleLabel;

  /// No description provided for @tapeAddWall.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar parede'**
  String get tapeAddWall;

  /// No description provided for @tapeRemoveWall.
  ///
  /// In pt, this message translates to:
  /// **'Remover parede'**
  String get tapeRemoveWall;

  /// No description provided for @tapeGap.
  ///
  /// In pt, this message translates to:
  /// **'Distância do fim ao início: {gap} m'**
  String tapeGap(String gap);

  /// No description provided for @tapeFinish.
  ///
  /// In pt, this message translates to:
  /// **'Concluir'**
  String get tapeFinish;

  /// No description provided for @tapeInvalid.
  ///
  /// In pt, this message translates to:
  /// **'Preencha todos os comprimentos com valores maiores que zero.'**
  String get tapeInvalid;

  /// No description provided for @walkTitle.
  ///
  /// In pt, this message translates to:
  /// **'Simular caminhada'**
  String get walkTitle;

  /// No description provided for @walkTemplate.
  ///
  /// In pt, this message translates to:
  /// **'Formato do cômodo'**
  String get walkTemplate;

  /// No description provided for @walkTemplateRectangle.
  ///
  /// In pt, this message translates to:
  /// **'Retângulo 4 × 3'**
  String get walkTemplateRectangle;

  /// No description provided for @walkTemplateL.
  ///
  /// In pt, this message translates to:
  /// **'L 6 × 4'**
  String get walkTemplateL;

  /// No description provided for @walkTemplateU.
  ///
  /// In pt, this message translates to:
  /// **'U 6 × 5'**
  String get walkTemplateU;

  /// No description provided for @walkTemplateChamfered.
  ///
  /// In pt, this message translates to:
  /// **'Canto a 45°'**
  String get walkTemplateChamfered;

  /// No description provided for @walkNoise.
  ///
  /// In pt, this message translates to:
  /// **'Ruído por marcação: {sigma} cm'**
  String walkNoise(String sigma);

  /// No description provided for @walkDrift.
  ///
  /// In pt, this message translates to:
  /// **'Drift acumulado do sensor'**
  String get walkDrift;

  /// No description provided for @walkStart.
  ///
  /// In pt, this message translates to:
  /// **'Iniciar caminhada'**
  String get walkStart;

  /// No description provided for @walkRunning.
  ///
  /// In pt, this message translates to:
  /// **'Caminhando…'**
  String get walkRunning;

  /// No description provided for @walkReview.
  ///
  /// In pt, this message translates to:
  /// **'Processar'**
  String get walkReview;

  /// No description provided for @walkSeed.
  ///
  /// In pt, this message translates to:
  /// **'Semente {seed}'**
  String walkSeed(int seed);

  /// No description provided for @reviewTitle.
  ///
  /// In pt, this message translates to:
  /// **'Revisar cômodo'**
  String get reviewTitle;

  /// No description provided for @reviewOrthogonalize.
  ///
  /// In pt, this message translates to:
  /// **'Alinhar paredes em 90°'**
  String get reviewOrthogonalize;

  /// No description provided for @reviewOrthogonalizeHint.
  ///
  /// In pt, this message translates to:
  /// **'Corrige pequenos desvios de ângulo. Paredes inclinadas de verdade são mantidas.'**
  String get reviewOrthogonalizeHint;

  /// No description provided for @reviewOrthoRejected.
  ///
  /// In pt, this message translates to:
  /// **'Alinhamento não aplicado: mudaria a forma além do limite seguro.'**
  String get reviewOrthoRejected;

  /// No description provided for @reviewClosureGap.
  ///
  /// In pt, this message translates to:
  /// **'Erro de fechamento distribuído: {gap} m'**
  String reviewClosureGap(String gap);

  /// No description provided for @reviewArea.
  ///
  /// In pt, this message translates to:
  /// **'Área'**
  String get reviewArea;

  /// No description provided for @reviewPerimeter.
  ///
  /// In pt, this message translates to:
  /// **'Perímetro'**
  String get reviewPerimeter;

  /// No description provided for @reviewNameLabel.
  ///
  /// In pt, this message translates to:
  /// **'Nome do cômodo'**
  String get reviewNameLabel;

  /// No description provided for @reviewTypeLabel.
  ///
  /// In pt, this message translates to:
  /// **'Tipo'**
  String get reviewTypeLabel;

  /// No description provided for @reviewNotClosedTitle.
  ///
  /// In pt, this message translates to:
  /// **'A forma não fechou'**
  String get reviewNotClosedTitle;

  /// No description provided for @reviewNotClosedBody.
  ///
  /// In pt, this message translates to:
  /// **'O fim do trajeto ficou a {gap} m do início. Confira as medidas ou feche mesmo assim, distribuindo o erro entre as paredes.'**
  String reviewNotClosedBody(String gap);

  /// No description provided for @reviewForceClose.
  ///
  /// In pt, this message translates to:
  /// **'Fechar mesmo assim'**
  String get reviewForceClose;

  /// No description provided for @reviewAdjust.
  ///
  /// In pt, this message translates to:
  /// **'Voltar e ajustar'**
  String get reviewAdjust;

  /// No description provided for @reviewMissingDraft.
  ///
  /// In pt, this message translates to:
  /// **'Nada para revisar. Volte e capture o cômodo.'**
  String get reviewMissingDraft;

  /// No description provided for @reviewSaved.
  ///
  /// In pt, this message translates to:
  /// **'Cômodo salvo.'**
  String get reviewSaved;

  /// No description provided for @failureTooFew.
  ///
  /// In pt, this message translates to:
  /// **'São necessários pelo menos 3 cantos distintos.'**
  String get failureTooFew;

  /// No description provided for @failureNonFinite.
  ///
  /// In pt, this message translates to:
  /// **'Há uma medida inválida.'**
  String get failureNonFinite;

  /// No description provided for @failureSelfIntersecting.
  ///
  /// In pt, this message translates to:
  /// **'As paredes se cruzam. Confira a ordem dos cantos.'**
  String get failureSelfIntersecting;

  /// No description provided for @failureDegenerate.
  ///
  /// In pt, this message translates to:
  /// **'Área muito pequena para um cômodo (mínimo 0,5 m²).'**
  String get failureDegenerate;

  /// No description provided for @failureGeneric.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível montar o cômodo com essas medidas.'**
  String get failureGeneric;

  /// No description provided for @roomTypeLivingRoom.
  ///
  /// In pt, this message translates to:
  /// **'Sala'**
  String get roomTypeLivingRoom;

  /// No description provided for @roomTypeBedroom.
  ///
  /// In pt, this message translates to:
  /// **'Quarto'**
  String get roomTypeBedroom;

  /// No description provided for @roomTypeSuite.
  ///
  /// In pt, this message translates to:
  /// **'Suíte'**
  String get roomTypeSuite;

  /// No description provided for @roomTypeKitchen.
  ///
  /// In pt, this message translates to:
  /// **'Cozinha'**
  String get roomTypeKitchen;

  /// No description provided for @roomTypeBathroom.
  ///
  /// In pt, this message translates to:
  /// **'Banheiro'**
  String get roomTypeBathroom;

  /// No description provided for @roomTypePowderRoom.
  ///
  /// In pt, this message translates to:
  /// **'Lavabo'**
  String get roomTypePowderRoom;

  /// No description provided for @roomTypeLaundry.
  ///
  /// In pt, this message translates to:
  /// **'Área de serviço'**
  String get roomTypeLaundry;

  /// No description provided for @roomTypeBalcony.
  ///
  /// In pt, this message translates to:
  /// **'Varanda'**
  String get roomTypeBalcony;

  /// No description provided for @roomTypeGarage.
  ///
  /// In pt, this message translates to:
  /// **'Garagem'**
  String get roomTypeGarage;

  /// No description provided for @roomTypeOffice.
  ///
  /// In pt, this message translates to:
  /// **'Escritório'**
  String get roomTypeOffice;

  /// No description provided for @roomTypeHallway.
  ///
  /// In pt, this message translates to:
  /// **'Circulação'**
  String get roomTypeHallway;

  /// No description provided for @roomTypeOther.
  ///
  /// In pt, this message translates to:
  /// **'Outro'**
  String get roomTypeOther;

  /// No description provided for @planHint.
  ///
  /// In pt, this message translates to:
  /// **'Arraste para mover, pince para zoom, toque duplo para enquadrar.'**
  String get planHint;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
