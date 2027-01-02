# Dad vs iPad (v1.7)

A 3-D sneaking game. You are Dad: find the kids playing on their iPads, grab the iPads and hide them.

**Play:** https://knnaposten-cyber.github.io/kid/

## How to play (single player)

1. Tap **Single Player**.
2. Sneak upstairs. The kids are in bed with their iPads.
3. Grab each iPad, then tap furniture or **Put it here** to hide it.
4. If the kids don't find one in time, you win the round. First to 3 wins.

## Controls

- **Walk:** joystick (bottom left)
- **Look around:** drag the screen
- **Jump:** Jump button
- **Doors and furniture:** Open Door and Open buttons
- **Menu:** ☰ (top left)

## Features

- House with a basement, two floors, bathrooms, home office and garage
- Mom, Kid, Sister and Brother
- Screen Time on the home office computer
- Dinner time when the timer reaches 100
- Supermarket trip, driving and editor mode
- English and Chinese (中文)
- Tutorial: tap a card on the home screen

## Multiplayer (Safari)

1. Both players open the game link.
2. One taps **Multiplayer → Create Room → Done**.
3. The other taps **Multiplayer → Online**, types the same code and taps **Join**.

## Wi-Fi version (two iPads)

Paste `LANContentView.swift` into `ContentView` in a new Swift Playgrounds App. Add the **Local Network** capability with the Bonjour services `_dadvsipad._tcp` and `_dadvsipad._udp`.

