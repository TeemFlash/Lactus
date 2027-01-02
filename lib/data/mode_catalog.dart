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
  GameMode.match => const RuleCard(
    'Матч магов',
    'Wizard Match',
    'Семь на семь. Телефон кладётся набок.',
    'Seven a side, with the phone on its side.',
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
    'Волшебники охотятся за мячом',
    'Wizards hunt the ball',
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
    'Ряды островов едут по кругу',
    'Rows of islands go round and round',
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
  WorldId.road => const RuleCard(
    'Долгая дорога',
    'The Long Road',
    'Девять земель до огненной горы',
    'Nine lands to the mountain of fire',
  ),
  WorldId.corsairs => const RuleCard(
    'Море корсаров',
    'Corsair Sea',
    'Палубы качает, мяч скатывается',
    'Decks heel and the ball rolls off',
  ),
  WorldId.winter => const RuleCard(
    'Зима за дверью',
    'Winter Behind the Door',
    'Мяч вязнет в снегу и замерзает',
    'Snow holds the ball, frost sets in',
  ),
  WorldId.jungle => const RuleCard(
    'Игра джунглей',
    'Jungle Game',
    'Кубики меняют правила в пути',
    'Dice change the rules on the way',
  ),
  WorldId.lamp => const RuleCard(
    'Город Аладдина',
    'City of Aladdin',
    'Лампа дарит второй бросок в воздухе',
    'The lamp grants a throw in mid-air',
  ),
  WorldId.fitness => const RuleCard(
    'Мир фитнеса',
    'World of Fitness',
    'Пять мест, у каждого своё правило',
    'Five places, a rule in each',
  ),
};

/// The names of the realms on the road through a world.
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
  Realm.hills => language.text('Зелёные холмы', 'Green Hills'),
  Realm.oldwood => language.text('Старый лес', 'Old Wood'),
  Realm.falls => language.text('Долина водопадов', 'Valley of Falls'),
  Realm.halls => language.text('Подгорные залы', 'Halls Below'),
  Realm.goldwood => language.text('Золотой лес', 'Golden Wood'),
  Realm.plains => language.text('Степь всадников', 'Plains of Riders'),
  Realm.whitecity => language.text('Белый город', 'White City'),
  Realm.blackland => language.text('Чёрная земля', 'Black Land'),
  Realm.doom => language.text('Огненная гора', 'Mountain of Fire'),
  Realm.gym => language.text('Железный зал', 'Iron Hall'),
  Realm.track => language.text('Беговой стадион', 'Running Track'),
  Realm.bounce => language.text('Батутный парк', 'Trampoline Park'),
  Realm.pool => language.text('Большой бассейн', 'Great Pool'),
  Realm.summit => language.text('Стена чемпионов', "Champions' Wall"),
};

/// What the dice of the Jungle Game have brought.
String diceName(DiceRule rule, AppLanguage language) => switch (rule) {
  DiceRule.wind => language.text('Кубики: ветер', 'Dice: wind'),
  DiceRule.springs => language.text('Кубики: батут', 'Dice: springs'),
  DiceRule.mirror => language.text('Кубики: зеркало', 'Dice: mirror'),
  DiceRule.night => language.text('Кубики: ночь', 'Dice: night'),
  DiceRule.walk => language.text('Кубики: острова идут', 'Dice: islands walk'),
  DiceRule.slide => language.text('Кубики: скользко', 'Dice: slippery'),
};
