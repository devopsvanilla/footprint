// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appTitle => 'FootPrint';

  @override
  String get commonCancel => 'Cancelar';

  @override
  String get commonDelete => 'Excluir';

  @override
  String get commonSave => 'Salvar';

  @override
  String get commonBack => 'Voltar';

  @override
  String get commonRetry => 'Tentar de novo';

  @override
  String get commonLoadError => 'Não foi possível carregar os dados.';

  @override
  String get commonNotFound => 'Item não encontrado.';

  @override
  String get legalDisclaimer =>
      'Medição aproximada. Não substitui levantamento técnico com responsável habilitado (ART/RRT).';

  @override
  String get projectsTitle => 'Imóveis';

  @override
  String get projectsEmpty =>
      'Nenhum imóvel ainda.\nToque em \"Novo imóvel\" para começar.';

  @override
  String get projectsNew => 'Novo imóvel';

  @override
  String get projectsNameLabel => 'Nome do imóvel';

  @override
  String get projectsNameHint => 'Ex.: Apto 302 — Rua das Flores';

  @override
  String get projectsNameRequired => 'Informe um nome.';

  @override
  String get projectsAddressLabel => 'Endereço (opcional)';

  @override
  String get projectsCreate => 'Criar';

  @override
  String get projectsDeleteTitle => 'Excluir imóvel?';

  @override
  String projectsDeleteBody(String name) {
    return 'O imóvel \"$name\" e todos os cômodos serão apagados deste aparelho.';
  }

  @override
  String projectsCreatedOn(String date) {
    return 'Criado em $date';
  }

  @override
  String get propertyTotalArea => 'Área interna total';

  @override
  String propertyRoomCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cômodos',
      one: '1 cômodo',
      zero: 'Nenhum cômodo',
    );
    return '$_temp0';
  }

  @override
  String get propertyNoRooms =>
      'Nenhum cômodo ainda.\nToque em \"Novo cômodo\" para medir o primeiro.';

  @override
  String get propertyNewRoom => 'Novo cômodo';

  @override
  String propertyRoomSubtitle(String type, String area, String perimeter) {
    return '$type · $area · perímetro $perimeter m';
  }

  @override
  String get propertyDeleteRoomTitle => 'Excluir cômodo?';

  @override
  String propertyDeleteRoomBody(String name) {
    return 'O cômodo \"$name\" será apagado.';
  }

  @override
  String get captureChooseTitle => 'Como medir o cômodo?';

  @override
  String get captureManualTitle => 'Desenhar na grade';

  @override
  String get captureManualBody =>
      'Toque nos cantos sobre uma grade em metros. Bom para copiar uma planta ou croqui.';

  @override
  String get captureTapeTitle => 'Medir com trena';

  @override
  String get captureTapeBody =>
      'Digite o comprimento de cada parede e para que lado vira em cada canto. O mais preciso hoje.';

  @override
  String get captureWalkTitle => 'Simular caminhada';

  @override
  String get captureWalkBody =>
      'Gera uma caminhada com ruído e drift de sensor para testar o processamento sem andar.';

  @override
  String get captureArTitle => 'Caminhar com AR';

  @override
  String get captureArBody =>
      'Marcar os cantos andando pelo cômodo com a câmera (ARCore/ARKit). Em breve.';

  @override
  String get manualTitle => 'Desenhar na grade';

  @override
  String get manualHint =>
      'Toque para marcar cada canto. Toque no primeiro canto para fechar.';

  @override
  String get manualSnap => 'Encaixe';

  @override
  String get manualUndo => 'Desfazer';

  @override
  String get manualClear => 'Limpar';

  @override
  String get manualFinish => 'Concluir';

  @override
  String manualPointCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cantos',
      one: '1 canto',
      zero: 'Nenhum canto',
    );
    return '$_temp0';
  }

  @override
  String get tapeTitle => 'Medir com trena';

  @override
  String get tapeHint =>
      'Comece num canto. Meça cada parede no sentido da caminhada e diga para que lado vira no canto seguinte. A última parede deve chegar ao canto inicial.';

  @override
  String tapeWallLabel(int index) {
    return 'Parede $index (m)';
  }

  @override
  String get tapeTurnLeft => 'Esquerda';

  @override
  String get tapeTurnRight => 'Direita';

  @override
  String get tapeAngleLabel => 'Ângulo (°)';

  @override
  String get tapeAddWall => 'Adicionar parede';

  @override
  String get tapeRemoveWall => 'Remover parede';

  @override
  String tapeGap(String gap) {
    return 'Distância do fim ao início: $gap m';
  }

  @override
  String get tapeFinish => 'Concluir';

  @override
  String get tapeInvalid =>
      'Preencha todos os comprimentos com valores maiores que zero.';

  @override
  String get walkTitle => 'Simular caminhada';

  @override
  String get walkTemplate => 'Formato do cômodo';

  @override
  String get walkTemplateRectangle => 'Retângulo 4 × 3';

  @override
  String get walkTemplateL => 'L 6 × 4';

  @override
  String get walkTemplateU => 'U 6 × 5';

  @override
  String get walkTemplateChamfered => 'Canto a 45°';

  @override
  String walkNoise(String sigma) {
    return 'Ruído por marcação: $sigma cm';
  }

  @override
  String get walkDrift => 'Drift acumulado do sensor';

  @override
  String get walkStart => 'Iniciar caminhada';

  @override
  String get walkRunning => 'Caminhando…';

  @override
  String get walkReview => 'Processar';

  @override
  String walkSeed(int seed) {
    return 'Semente $seed';
  }

  @override
  String get reviewTitle => 'Revisar cômodo';

  @override
  String get reviewOrthogonalize => 'Alinhar paredes em 90°';

  @override
  String get reviewOrthogonalizeHint =>
      'Corrige pequenos desvios de ângulo. Paredes inclinadas de verdade são mantidas.';

  @override
  String get reviewOrthoRejected =>
      'Alinhamento não aplicado: mudaria a forma além do limite seguro.';

  @override
  String reviewClosureGap(String gap) {
    return 'Erro de fechamento distribuído: $gap m';
  }

  @override
  String get reviewArea => 'Área';

  @override
  String get reviewPerimeter => 'Perímetro';

  @override
  String get reviewNameLabel => 'Nome do cômodo';

  @override
  String get reviewTypeLabel => 'Tipo';

  @override
  String get reviewNotClosedTitle => 'A forma não fechou';

  @override
  String reviewNotClosedBody(String gap) {
    return 'O fim do trajeto ficou a $gap m do início. Confira as medidas ou feche mesmo assim, distribuindo o erro entre as paredes.';
  }

  @override
  String get reviewForceClose => 'Fechar mesmo assim';

  @override
  String get reviewAdjust => 'Voltar e ajustar';

  @override
  String get reviewMissingDraft =>
      'Nada para revisar. Volte e capture o cômodo.';

  @override
  String get reviewSaved => 'Cômodo salvo.';

  @override
  String get failureTooFew => 'São necessários pelo menos 3 cantos distintos.';

  @override
  String get failureNonFinite => 'Há uma medida inválida.';

  @override
  String get failureSelfIntersecting =>
      'As paredes se cruzam. Confira a ordem dos cantos.';

  @override
  String get failureDegenerate =>
      'Área muito pequena para um cômodo (mínimo 0,5 m²).';

  @override
  String get failureGeneric =>
      'Não foi possível montar o cômodo com essas medidas.';

  @override
  String get roomTypeLivingRoom => 'Sala';

  @override
  String get roomTypeBedroom => 'Quarto';

  @override
  String get roomTypeSuite => 'Suíte';

  @override
  String get roomTypeKitchen => 'Cozinha';

  @override
  String get roomTypeBathroom => 'Banheiro';

  @override
  String get roomTypePowderRoom => 'Lavabo';

  @override
  String get roomTypeLaundry => 'Área de serviço';

  @override
  String get roomTypeBalcony => 'Varanda';

  @override
  String get roomTypeGarage => 'Garagem';

  @override
  String get roomTypeOffice => 'Escritório';

  @override
  String get roomTypeHallway => 'Circulação';

  @override
  String get roomTypeOther => 'Outro';

  @override
  String get planHint =>
      'Arraste para mover, pince para zoom, toque duplo para enquadrar.';
}
