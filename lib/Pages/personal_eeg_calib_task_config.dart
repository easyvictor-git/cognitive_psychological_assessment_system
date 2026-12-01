/// 180 秒个体化诱发校准（论文 B pilot）
const String kPersonalCalibParadigmName = 'EEG_PERSONAL_CALIB';
const String kPersonalCalibDisplayTitle = '脑电校准';
const String kPersonalCalibProtocolId = 'personal_calib_frontal5_v1_pilot';
const String kPersonalCalibParadigmVersion = '1.0.0-pilot';
const String kPersonalCalibMontageId = 'frontal5_f7_fp1_fpz_fp2_f8_ref_bias';

/// 单阶段定义（时间表来自 PAPER_B 归档 §6.2）
class PersonalCalibPhaseSpec {
  const PersonalCalibPhaseSpec({
    required this.id,
    required this.label,
    required this.startMs,
    required this.endMs,
    required this.kind,
    this.instructionMs = 0,
    this.demoMs = 0,
    this.audioKey,
    this.subtitle = '',
  });

  final String id;
  final String label;
  final int startMs;
  final int endMs;
  final PersonalCalibPhaseKind kind;
  /// 阶段开头说明区时长（如睁眼 3s 说明 + 15s 注视）
  final int instructionMs;
  /// 动作演示区（通常 4s）
  final int demoMs;
  /// 对应 assets/sounds/personal_calib/zh-CN/v1/{key}.wav
  final String? audioKey;
  final String subtitle;

  int get durationMs => endMs - startMs;
  int get actionStartMs => startMs + instructionMs + demoMs;
}

enum PersonalCalibPhaseKind {
  intro,
  eyesOpen,
  eyesClosed,
  blink,
  saccadeHorizontal,
  saccadeVertical,
  browRaise,
  frown,
  jawClench,
  headTurn,
  headNod,
  recovery,
}

/// 冻结 pilot 时间表（总时长 180s）
class PersonalCalibTaskConfig {
  PersonalCalibTaskConfig();

  static const totalDurationMs = 180000;
  static const viewingDistanceCmTarget = 50;
  static const orientation = 'landscape';

  static const audioRoot = 'audio/personal_calib/zh-CN/v1';
  static const audioExtension = 'mp3';

  List<PersonalCalibPhaseSpec> get phases => const [
        PersonalCalibPhaseSpec(
          id: 'intro',
          label: '总说明',
          startMs: 0,
          endMs: 10000,
          kind: PersonalCalibPhaseKind.intro,
          instructionMs: 10000,
          audioKey: 'intro',
          subtitle: '请保持坐姿，双手自然放好，全程不需要触摸屏幕。',
        ),
        PersonalCalibPhaseSpec(
          id: 'eyes_open',
          label: '睁眼中央注视',
          startMs: 10000,
          endMs: 28000,
          kind: PersonalCalibPhaseKind.eyesOpen,
          instructionMs: 3000,
          audioKey: 'eyes_open',
          subtitle: '注视中央十字，保持头部不动，尽量不要眨眼。',
        ),
        PersonalCalibPhaseSpec(
          id: 'eyes_closed',
          label: '闭眼静息',
          startMs: 28000,
          endMs: 48000,
          kind: PersonalCalibPhaseKind.eyesClosed,
          instructionMs: 2000,
          audioKey: 'eyes_closed_start',
          subtitle: '请轻轻闭上眼睛，保持放松和安静。',
        ),
        PersonalCalibPhaseSpec(
          id: 'blink',
          label: '主动眨眼',
          startMs: 48000,
          endMs: 62000,
          kind: PersonalCalibPhaseKind.blink,
          demoMs: 4000,
          audioKey: 'blink',
          subtitle: '请在眼睛图标闭合时，眨眼一次。',
        ),
        PersonalCalibPhaseSpec(
          id: 'saccade_h',
          label: '水平眼动',
          startMs: 62000,
          endMs: 78000,
          kind: PersonalCalibPhaseKind.saccadeHorizontal,
          demoMs: 4000,
          audioKey: 'saccade_h',
          subtitle: '只移动眼睛，跟随目标左右移动，不要转头。',
        ),
        PersonalCalibPhaseSpec(
          id: 'saccade_v',
          label: '垂直眼动',
          startMs: 78000,
          endMs: 94000,
          kind: PersonalCalibPhaseKind.saccadeVertical,
          demoMs: 4000,
          audioKey: 'saccade_v',
          subtitle: '只移动眼睛，跟随目标上下移动，不要抬头或低头。',
        ),
        PersonalCalibPhaseSpec(
          id: 'brow_raise',
          label: '抬眉',
          startMs: 94000,
          endMs: 110000,
          kind: PersonalCalibPhaseKind.browRaise,
          demoMs: 4000,
          audioKey: 'brow_raise',
          subtitle: '按画面提示轻轻抬眉，然后放松。',
        ),
        PersonalCalibPhaseSpec(
          id: 'frown',
          label: '皱眉',
          startMs: 110000,
          endMs: 126000,
          kind: PersonalCalibPhaseKind.frown,
          demoMs: 4000,
          audioKey: 'frown',
          subtitle: '按画面提示轻轻皱眉，然后放松。',
        ),
        PersonalCalibPhaseSpec(
          id: 'jaw_clench',
          label: '轻咬牙',
          startMs: 126000,
          endMs: 142000,
          kind: PersonalCalibPhaseKind.jawClench,
          demoMs: 4000,
          audioKey: 'jaw',
          subtitle: '轻轻咬合牙齿，然后放松。不要用力，如有不适请保持放松。',
        ),
        PersonalCalibPhaseSpec(
          id: 'head_turn',
          label: '左右转头',
          startMs: 142000,
          endMs: 158000,
          kind: PersonalCalibPhaseKind.headTurn,
          demoMs: 4000,
          audioKey: 'head_yaw',
          subtitle: '保持身体和屏幕不动，按提示缓慢左右转头并回到中央。',
        ),
        PersonalCalibPhaseSpec(
          id: 'head_nod',
          label: '点头',
          startMs: 158000,
          endMs: 174000,
          kind: PersonalCalibPhaseKind.headNod,
          demoMs: 4000,
          audioKey: 'head_pitch',
          subtitle: '按提示缓慢低头、回中、轻抬头并回到中央。',
        ),
        PersonalCalibPhaseSpec(
          id: 'recovery',
          label: '自然恢复',
          startMs: 174000,
          endMs: 180000,
          kind: PersonalCalibPhaseKind.recovery,
          instructionMs: 6000,
          audioKey: 'outro',
          subtitle: '校准完成，请保持坐姿，准备进入正式任务。',
        ),
      ];

  Map<String, dynamic> toJson() => {
        'protocolId': kPersonalCalibProtocolId,
        'paradigmVersion': kPersonalCalibParadigmVersion,
        'montageId': kPersonalCalibMontageId,
        'totalDurationMs': totalDurationMs,
        'viewingDistanceCmTarget': viewingDistanceCmTarget,
        'orientation': orientation,
        'phases': phases
            .map(
              (p) => {
                'id': p.id,
                'label': p.label,
                'startMs': p.startMs,
                'endMs': p.endMs,
                'kind': p.kind.name,
                'instructionMs': p.instructionMs,
                'demoMs': p.demoMs,
                'audioKey': p.audioKey,
              },
            )
            .toList(),
      };
}
