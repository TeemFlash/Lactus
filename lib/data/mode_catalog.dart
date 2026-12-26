import '../game_core/game_mode.dart';
import '../game_core/worlds.dart';
import 'app_language.dart';

/// The name of a mode or a dimension and one line on what is different
/// about it, in both languages.
class RuleCard {
  const RuleCard(this.nameRu, this.nameEn, this.lineRu, this.lineEn);

  final String nameRu;
  final String nameEn;
  final String lineRu;
  final String lineEn;

  String nameFor(AppLanguage language) => language.text(nameRu, nameEn);
  String lineFor(AppLanguage language) => language.text(lineRu, lineEn);
}

RuleCard modeCard(GameMode mode) => switch (mode) {
  GameMode.journey => const RuleCard(
    'Путешествие',
    'Journey',
    'Порталы ведут куда угодно. Играй, пока мяч не упал.',
    'Portals lead anywhere. Play until the ball falls.',
  ),
  GameMode.sprint => const RuleCard(
    'Спринт',
    'Sprint',
    '40 секунд. Каждый остров и портал добавляют время.',
    '40 seconds. Every island and portal adds time.',
  ),
  GameMode.flood => const RuleCard(
    'Потоп',
    'Flood',
    'Лава поднимается в каждом измерении.',
    'Lava rises in every dimension.',
  ),
  GameMode.chaos => const RuleCard(
    'Хаос',
    'Chaos',
    'Каждый портал перемешивает правила измерений.',
    'Every portal shuffles the rules of the dimensions.',
  ),
  GameMode.tour => const RuleCard(
    'Кругосветка',
    'Grand Tour',
    'Пройди через все измерения и вернись домой.',
    'Go through every dimension and come back home.',
  ),
  GameMode.single => const RuleCard(
    'Одно измерение',
    'One Dimension',
    'Бесконечная дорога в мире на выбор.',
    'An endless road in a world of your choice.',
  ),
};

RuleCard worldCard(WorldId world) => switch (world) {
  WorldId.home => const RuleCard(
    'Пиксельные земли',
    'Pixel Lands',
    'Обычные правила',
    'Plain rules',
  ),
  WorldId.ice => const RuleCard(
    'Ледяной пик',
    'Ice Peak',
    'Скользко, мяч замерзает',
    'Slippery, the ball freezes',
  ),
  WorldId.moon => const RuleCard(
    'Луна',
    'The Moon',
    'Слабое притяжение',
    'Low gravity',
  ),
  WorldId.fire => const RuleCard(
    'Огненные земли',
    'Ember Lands',
    'Снизу поднимается лава',
    'Lava rises from below',
  ),
  WorldId.stadium => const RuleCard(
    'Стадион магов',
    'Wizard Stadium',
    'Матч семь на семь',
    'A match, seven a side',
  ),
  WorldId.olympus => const RuleCard(
    'Олимп',
    'Olympus',
    'Облака подбрасывают мяч',
    'Clouds throw the ball up',
  ),
  WorldId.asgard => const RuleCard(
    'Асгард',
    'Asgard',
    'Девять миров, девять правил',
    'Nine worlds, nine rules',
  ),
  WorldId.atlantis => const RuleCard(
    'Атлантида',
    'Atlantis',
    'Под водой есть второй рывок',
    'A second stroke under water',
  ),
  WorldId.underworld => const RuleCard(
    'Царство мёртвых',
    'The Underworld',
    'Темно, светит только мяч',
    'Dark but for the ball',
  ),
  WorldId.sands => const RuleCard(
    'Пески Ра',
    'Sands of Ra',
    'Мяч тяжёлый, острова тонут',
    'Heavy ball, sinking islands',
  ),
  WorldId.tengri => const RuleCard(
    'Небо Тенгри',
    'Sky of Tengri',
    'Стен нет, край ведёт на другой край',
    'No walls: one side leads to the other',
  ),
  WorldId.spirits => const RuleCard(
    'Страна духов',
    'Land of Spirits',
    'Лево и право поменялись',
    'Left and right are swapped',
  ),
  WorldId.sun => const RuleCard(
    'Город Солнца',
    'City of the Sun',
    'Острова едут, прицел держит время',
    'Islands glide, aiming holds time',
  ),
};

/// The names of the realms on the way up the world tree.
String realmName(Realm realm, AppLanguage language) => switch (realm) {
  Realm.helheim => language.text('Хельхейм', 'Helheim'),
  Realm.niflheim => language.text('Нифльхейм', 'Niflheim'),
  Realm.muspelheim => language.text('Муспельхейм', 'Muspelheim'),
  Realm.svartalfheim => language.text('Свартальвхейм', 'Svartalfheim'),
  Realm.jotunheim => language.text('Йотунхейм', 'Jotunheim'),
  Realm.midgard => language.text('Мидгард', 'Midgard'),
  Realm.vanaheim => language.text('Ванахейм', 'Vanaheim'),
  Realm.alfheim => language.text('Альвхейм', 'Alfheim'),
  Realm.asgard => language.text('Асгард', 'Asgard'),
};
