import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'animal_provider.dart';

// ── Animal data ───────────────────────────────────────────────────────────────

class _AnimalDef {
  const _AnimalDef({
    required this.id,
    required this.name,
    required this.emoji,
    required this.facts,
  });

  final String id;
  final String name;
  final String emoji;
  final List<String> facts;

  String get imagePath => 'assets/images/animals/$id.jpg';
}

const _kAnimals = <_AnimalDef>[
  _AnimalDef(
    id: 'bear', name: 'Bear', emoji: '🐻',
    facts: [
      'Bears can smell food from 20 miles away!',
      'Bears sleep all winter long — it\'s called hibernation!',
      'A baby bear is called a cub.',
      'Bears are excellent swimmers and love to fish!',
    ],
  ),
  _AnimalDef(
    id: 'cheetah', name: 'Cheetah', emoji: '🐆',
    facts: [
      'The cheetah is the fastest land animal — as fast as a car!',
      'Cheetahs have black tear marks on their face.',
      'Unlike other big cats, cheetahs cannot roar — they chirp!',
      'A baby cheetah is called a cub.',
    ],
  ),
  _AnimalDef(
    id: 'crane', name: 'Crane', emoji: '🦢',
    facts: [
      'Cranes fly thousands of miles to find warm weather!',
      'Cranes dance to impress their friends!',
      'Some cranes live for over 80 years!',
      'Cranes stand on one leg to rest and stay warm.',
    ],
  ),
  _AnimalDef(
    id: 'crocodile', name: 'Crocodile', emoji: '🐊',
    facts: [
      'Crocodiles have been on Earth for over 200 million years!',
      'Crocodiles can hold their breath for over an hour!',
      'Crocodile tears are real — they cry while eating to keep eyes wet!',
      'Crocodiles are cold-blooded and love to sun themselves.',
    ],
  ),
  _AnimalDef(
    id: 'crow', name: 'Crow', emoji: '🐦',
    facts: [
      'Crows are one of the smartest birds — they can solve puzzles!',
      'Crows remember human faces for years!',
      'Crows use tools to get hard-to-reach food!',
      'Crows sometimes bring gifts to people who are kind to them!',
    ],
  ),
  _AnimalDef(
    id: 'deer', name: 'Deer', emoji: '🦌',
    facts: [
      'Male deer grow brand new antlers every single year!',
      'Deer can run up to 30 miles per hour!',
      'Baby deer are called fawns and have white spots to hide.',
      'Deer can jump over 10 feet high!',
    ],
  ),
  _AnimalDef(
    id: 'dog', name: 'Dog', emoji: '🐕',
    facts: [
      'Dogs can smell 100,000 times better than humans!',
      'Dogs have been friends with humans for over 15,000 years!',
      'Dogs wag their tail to show they are happy!',
      'Dogs dream just like people do when they sleep!',
    ],
  ),
  _AnimalDef(
    id: 'dolphin', name: 'Dolphin', emoji: '🐬',
    facts: [
      'Dolphins talk to each other using clicks and whistles!',
      'Dolphins sleep with one eye open to stay safe!',
      'A group of dolphins is called a pod.',
      'Dolphins are so smart they can recognise themselves in a mirror!',
    ],
  ),
  _AnimalDef(
    id: 'flamingo', name: 'Flamingo', emoji: '🦩',
    facts: [
      'Flamingos are pink because of the food they eat!',
      'Flamingos stand on one leg to stay warm.',
      'Baby flamingos are born white and turn pink later!',
      'Flamingos live in huge groups called flocks — sometimes millions!',
    ],
  ),
  _AnimalDef(
    id: 'hippo', name: 'Hippo', emoji: '🦛',
    facts: [
      'Hippos can run faster than humans despite their giant size!',
      'Hippos spend most of the day in water to stay cool.',
      'Hippos make their own pink sunscreen from their skin!',
      'A baby hippo can swim before it can walk!',
    ],
  ),
  _AnimalDef(
    id: 'honeybadger', name: 'Honey Badger', emoji: '🦡',
    facts: [
      'The honey badger is one of the bravest animals in the world!',
      'Honey badgers can escape from almost any cage!',
      'They are called honey badgers because they love honey!',
      'Honey badgers have very thick skin that protects them from bites!',
    ],
  ),
  _AnimalDef(
    id: 'horse', name: 'Horse', emoji: '🐴',
    facts: [
      'Horses can sleep both standing up and lying down!',
      'A horse\'s teeth never stop growing!',
      'Baby horses can walk and run just hours after being born!',
      'Horses communicate by moving their ears and tail.',
    ],
  ),
  _AnimalDef(
    id: 'hyena', name: 'Hyena', emoji: '🐾',
    facts: [
      'Hyenas laugh when they are excited — not when something is funny!',
      'Hyenas are more closely related to cats than dogs!',
      'Female hyenas are the leaders of the group!',
      'Hyenas have one of the strongest bites of any land animal.',
    ],
  ),
  _AnimalDef(
    id: 'koala', name: 'Koala', emoji: '🐨',
    facts: [
      'Koalas sleep up to 22 hours a day!',
      'Koalas only eat eucalyptus leaves, which are poisonous to most animals!',
      'Baby koalas are called joeys and live in their mum\'s pouch!',
      'Koalas have fingerprints just like humans!',
    ],
  ),
  _AnimalDef(
    id: 'leopard', name: 'Leopard', emoji: '🐆',
    facts: [
      'Leopards are excellent climbers and often sleep in trees!',
      'Leopards drag their food up into trees to keep it safe.',
      'Each leopard has a unique spot pattern — like fingerprints!',
      'Leopards are the strongest climbers of all the big cats.',
    ],
  ),
  _AnimalDef(
    id: 'lion', name: 'Lion', emoji: '🦁',
    facts: [
      'A lion\'s roar can be heard from 5 miles away!',
      'Lions sleep up to 20 hours a day!',
      'Female lions do most of the hunting for the pride.',
      'A group of lions is called a pride.',
    ],
  ),
  _AnimalDef(
    id: 'manatee', name: 'Manatee', emoji: '🐄',
    facts: [
      'Manatees are sometimes called sea cows!',
      'Manatees eat only plants and must come up to breathe air.',
      'Manatees are related to elephants — can you believe it?',
      'Manatees are very gentle and move slowly through the water.',
    ],
  ),
  _AnimalDef(
    id: 'moose', name: 'Moose', emoji: '🫎',
    facts: [
      'A moose\'s antlers can grow up to 6 feet wide!',
      'Moose are excellent swimmers and love to eat water plants!',
      'Baby moose can swim when they are just a few weeks old!',
      'Moose are the largest members of the deer family.',
    ],
  ),
  _AnimalDef(
    id: 'orca', name: 'Orca', emoji: '🐋',
    facts: [
      'Orcas are the largest members of the dolphin family!',
      'Orcas live in family groups and stay together their whole lives!',
      'Orcas are sometimes called killer whales but they are dolphins!',
      'Each orca family has its own unique calls and language!',
    ],
  ),
  _AnimalDef(
    id: 'ostrich', name: 'Ostrich', emoji: '🦤',
    facts: [
      'The ostrich is the largest bird in the world but it cannot fly!',
      'Ostriches run up to 45 miles per hour — faster than a horse!',
      'Ostriches have the biggest eyes of any land animal!',
      'An ostrich egg is the largest egg of any bird alive today.',
    ],
  ),
  _AnimalDef(
    id: 'owl', name: 'Owl', emoji: '🦉',
    facts: [
      'Owls can turn their heads almost all the way around!',
      'Owls are silent flyers — they hunt without making any sound!',
      'A baby owl is called an owlet!',
      'Owls can see in almost complete darkness.',
    ],
  ),
  _AnimalDef(
    id: 'ox', name: 'Ox', emoji: '🐂',
    facts: [
      'Oxen are very strong and have helped farmers for thousands of years!',
      'Oxen can pull loads heavier than an elephant!',
      'Oxen are actually trained cattle — bulls or cows used for work.',
      'Oxen are calm and patient animals that listen to their owners.',
    ],
  ),
  _AnimalDef(
    id: 'panda', name: 'Giant Panda', emoji: '🐼',
    facts: [
      'Giant pandas eat bamboo for up to 14 hours every day!',
      'A newborn panda is smaller than a mouse!',
      'Pandas have a special extra thumb to help them grip bamboo.',
      'Giant pandas are one of the rarest animals in the world.',
    ],
  ),
  _AnimalDef(
    id: 'parrot', name: 'Parrot', emoji: '🦜',
    facts: [
      'Parrots can copy human speech and sounds!',
      'Some parrots live for over 80 years!',
      'Parrots use their beak and feet like hands to hold food.',
      'Parrots are very social and love to play and learn.',
    ],
  ),
  _AnimalDef(
    id: 'peacock', name: 'Peacock', emoji: '🦚',
    facts: [
      'Only male peacocks have colourful feathers to impress females!',
      'A peacock\'s tail feathers can be over 6 feet long!',
      'Peacocks can fly short distances despite their huge tails!',
      'A group of peacocks is called a muster or a party!',
    ],
  ),
  _AnimalDef(
    id: 'penguin', name: 'Penguin', emoji: '🐧',
    facts: [
      'Penguins cannot fly but they are amazing swimmers!',
      'Penguins huddle together to share warmth in cold weather.',
      'Male penguins keep the egg warm by balancing it on their feet!',
      'Penguins mate for life and find the same partner every year.',
    ],
  ),
  _AnimalDef(
    id: 'rhino', name: 'Rhino', emoji: '🦏',
    facts: [
      'A rhino\'s horn is made of the same material as your fingernails!',
      'Rhinos love to roll in mud to protect their skin from the sun.',
      'White rhinos are actually grey — the name was a misunderstanding!',
      'Rhinos have very poor eyesight but an excellent sense of smell.',
    ],
  ),
  _AnimalDef(
    id: 'shark', name: 'Shark', emoji: '🦈',
    facts: [
      'Sharks have been on Earth longer than trees — 450 million years!',
      'Sharks grow new teeth their whole life — up to 50,000 teeth!',
      'Most sharks must keep swimming to breathe.',
      'Sharks can detect a single drop of blood from far away!',
    ],
  ),
  _AnimalDef(
    id: 'tiger', name: 'Tiger', emoji: '🐯',
    facts: [
      'No two tigers have the same stripe pattern — like fingerprints!',
      'Tigers love water and are excellent swimmers!',
      'A tiger\'s roar can be heard from 2 miles away!',
      'Tigers are the largest wild cats in the world.',
    ],
  ),
  _AnimalDef(
    id: 'whale', name: 'Whale', emoji: '🐋',
    facts: [
      'Whales sing songs to talk to each other — some songs last hours!',
      'Blue whales are the largest animals ever to live on Earth!',
      'Whales breathe air through a hole on top of their head.',
      'A whale\'s heartbeat can be heard from 2 miles away!',
    ],
  ),
  _AnimalDef(
    id: 'wildboar', name: 'Wild Boar', emoji: '🐗',
    facts: [
      'Wild boars have sharp tusks they use to dig for food!',
      'Wild boars are excellent swimmers!',
      'Baby wild boars have stripes to help them hide in the forest.',
      'Wild boars have an amazing sense of smell — better than a dog!',
    ],
  ),
  _AnimalDef(
    id: 'wolf', name: 'Wolf', emoji: '🐺',
    facts: [
      'Wolves howl to talk to their family members far away!',
      'Wolves live and hunt in family groups called packs.',
      'Wolf pups are born with blue eyes that turn yellow as they grow!',
      'Wolves are the ancestors of all pet dogs!',
    ],
  ),
];

// ── Screen ────────────────────────────────────────────────────────────────────

class AnimalKingdomScreen extends ConsumerStatefulWidget {
  const AnimalKingdomScreen({super.key});

  @override
  ConsumerState<AnimalKingdomScreen> createState() =>
      _AnimalKingdomScreenState();
}

class _AnimalKingdomScreenState extends ConsumerState<AnimalKingdomScreen> {
  late final FlutterTts _tts;

  @override
  void initState() {
    super.initState();
    _tts = FlutterTts()
      ..setSpeechRate(0.48)
      ..setVolume(1.0);
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  void _openAnimal(_AnimalDef animal) {
    ref.read(animalProvider.notifier).discover(animal.id);
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _AnimalPanel(animal: animal, tts: _tts),
    );
  }

  @override
  Widget build(BuildContext context) {
    final discovered = ref.watch(animalProvider);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF052E16),
              Color(0xFF14532D),
              Color(0xFF166534),
              Color(0xFF15803D),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // ── Header ──────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 16, 0),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_ios_new_rounded,
                          color: Colors.white),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Animal Kingdom 🦁',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              shadows: [
                                Shadow(color: Colors.black54, blurRadius: 6)
                              ],
                            ),
                          ),
                          Text(
                            '${discovered.length} / ${_kAnimals.length} discovered',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.70),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              // ── Progress bar ────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: discovered.length / _kAnimals.length,
                    minHeight: 6,
                    backgroundColor: Colors.white.withValues(alpha: 0.15),
                    valueColor:
                        const AlwaysStoppedAnimation(Color(0xFF4ADE80)),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // ── Grid ────────────────────────────────────────────────
              Expanded(
                child: GridView.builder(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 0.82,
                  ),
                  itemCount: _kAnimals.length,
                  itemBuilder: (_, i) {
                    final a = _kAnimals[i];
                    final isDiscovered = discovered.contains(a.id);
                    return _AnimalCard(
                      animal: a,
                      isDiscovered: isDiscovered,
                      onTap: () => _openAnimal(a),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Animal card (grid) ────────────────────────────────────────────────────────

class _AnimalCard extends StatelessWidget {
  const _AnimalCard({
    required this.animal,
    required this.isDiscovered,
    required this.onTap,
  });

  final _AnimalDef animal;
  final bool isDiscovered;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: Colors.white.withValues(alpha: 0.08),
          border: Border.all(
            color: isDiscovered
                ? const Color(0xFF4ADE80).withValues(alpha: 0.60)
                : Colors.white.withValues(alpha: 0.12),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Animal image
              Image.asset(
                animal.imagePath,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Center(
                  child: Text(animal.emoji,
                      style: const TextStyle(fontSize: 48)),
                ),
              ),

              // Bottom gradient + name
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding:
                      const EdgeInsets.fromLTRB(6, 16, 6, 7),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Color(0xDD000000)],
                    ),
                  ),
                  child: Text(
                    animal.name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      shadows: [Shadow(color: Colors.black, blurRadius: 4)],
                    ),
                  ),
                ),
              ),

              // Discovered star badge
              if (isDiscovered)
                Positioned(
                  top: 6,
                  right: 6,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade600,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.amber.withValues(alpha: 0.6),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                    child: const Icon(Icons.star_rounded,
                        color: Colors.white, size: 12),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Info panel (bottom sheet) ─────────────────────────────────────────────────

class _AnimalPanel extends StatefulWidget {
  const _AnimalPanel({required this.animal, required this.tts});
  final _AnimalDef animal;
  final FlutterTts tts;

  @override
  State<_AnimalPanel> createState() => _AnimalPanelState();
}

class _AnimalPanelState extends State<_AnimalPanel> {
  int _factIdx = 0;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 350), _speakFact);
  }

  void _speakFact() {
    if (!mounted) return;
    widget.tts.speak(widget.animal.facts[_factIdx]);
  }

  void _nextFact() {
    setState(() {
      _factIdx = (_factIdx + 1) % widget.animal.facts.length;
    });
    _speakFact();
  }

  void _prevFact() {
    setState(() {
      _factIdx =
          (_factIdx - 1 + widget.animal.facts.length) % widget.animal.facts.length;
    });
    _speakFact();
  }

  @override
  Widget build(BuildContext context) {
    final facts = widget.animal.facts;
    final mq = MediaQuery.of(context);
    final screenH = mq.size.height;
    final bottomPad = mq.viewPadding.bottom;
    final imgH = (screenH * 0.30).clamp(180.0, 280.0);

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF052E16), Color(0xFF14532D), Color(0xFF1A2E1A)],
        ),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.only(bottom: bottomPad > 0 ? 0 : 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag handle
              const SizedBox(height: 12),
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.30),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Animal image — contain so nothing gets cut off
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    height: imgH,
                    width: double.infinity,
                    color: Colors.black.withValues(alpha: 0.30),
                    child: Image.asset(
                      widget.animal.imagePath,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => Center(
                        child: Text(widget.animal.emoji,
                            style: const TextStyle(fontSize: 80)),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Name + emoji
              Text(
                '${widget.animal.emoji}  ${widget.animal.name}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  shadows: [Shadow(color: Colors.black38, blurRadius: 4)],
                ),
              ),

              const SizedBox(height: 14),

              // Fact card with prev/next — no Expanded, intrinsic height
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: GestureDetector(
                  onTap: _speakFact,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(4, 14, 4, 14),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.18),
                      ),
                    ),
                    child: Row(
                      children: [
                        // Prev
                        IconButton(
                          onPressed: facts.length > 1 ? _prevFact : null,
                        icon: Icon(
                          Icons.chevron_left_rounded,
                          color: facts.length > 1
                              ? Colors.white
                              : Colors.white24,
                          size: 28,
                        ),
                      ),

                      // Fact text
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.lightbulb_rounded,
                                color: Color(0xFF4ADE80), size: 20),
                            const SizedBox(height: 6),
                            Text(
                              facts[_factIdx],
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Next
                      IconButton(
                        onPressed: facts.length > 1 ? _nextFact : null,
                        icon: Icon(
                          Icons.chevron_right_rounded,
                          color: facts.length > 1
                              ? Colors.white
                              : Colors.white24,
                          size: 28,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

              const SizedBox(height: 12),

              // Dot indicators
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(facts.length, (i) {
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: i == _factIdx ? 20 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _factIdx
                          ? const Color(0xFF4ADE80)
                          : Colors.white.withValues(alpha: 0.30),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              ),

              const SizedBox(height: 8),

              // Tap hint
              Text(
                'Tap the card to hear it read aloud',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.45),
                  fontSize: 11,
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
