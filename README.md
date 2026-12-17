<p align="center">
  <img width="2560" height="800" alt="banner" src="https://github.com/user-attachments/assets/4ba5f265-0384-4ab7-b4da-326214ddeb4a" />
</p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-FFC247?style=for-the-badge&labelColor=1A1816" alt="License: MIT"></a>
  <a href="https://godotengine.org"><img src="https://img.shields.io/badge/Godot-4.5%2B-FFC247?style=for-the-badge&logo=godotengine&logoColor=FFC247&labelColor=1A1816" alt="Godot 4.5+"></a>
  <img src="https://img.shields.io/badge/price-free%20forever-FFC247?style=for-the-badge&labelColor=1A1816" alt="Free forever">
</p>

---

**ANgin** – *[A]dventure E[Ngin]e* is a graph-first and data-driven Godot addon for building branching adventure games.
ANgin started as a template for a first person adventure game like Myst or Neyyah and became something more along the way. Text and audio adventures are also doable as well as visual novels!

<p align="center">
  <img width="2560" height="800" alt="nodes" src="https://github.com/user-attachments/assets/a03a59f5-e17d-4a25-9bea-897ec2877c7e" />
</p>

## Features

- **Graph view**, you can organize your adventure in graphs. Split your adventure in chapters or whatever suits best for you!
- **Hotspots, custom cursors and overlays**, the bread and butter for adventure games. Let "something" happen if you click on a certain spot, special cursor for hovers or interaction states and whatnot.
- **Locations & traversal**, each location has an image and you can transition from one image to another. Other people would call it: "diashow simulator" ;).
- **Context, Requirements & Effects**: one central system TO RULE THEM ALL! Just kidding, you define your data model in the context, requirements check something against the context (true/false) and an effect changes the context. This system allows puzzles, a puzzle dependency graph and in depth game systems
- **Configurability**: I've tried to follow a strict distinction between "Editor" and "Runtime". Define the adventure inside the engine and the runtime "just" uses that definition in order to make the adventure playable. Therefore: feel free, to model the context however you like, reorder ANgin docks, add custom cursors or interpret the whole `ANginGameDefinition` as something entirely different (I personally used ANgin as a dialogue system in a project before for example).

Oh, before I forget: [Showcase](https://angin.tools/showcase/) - try out "The Alchemist's Dilemma"! A short interactive audio novel made with ANgin :).

## 💛 Open source and forever free.

ANgin (Godot Addon) is MIT-licensed and will stay **free forever**.
In the middle of the development I've decided to split it up. ANgin# (ANginSharp) is the standalone version that is also a commercial release. ANgin itself will stay free and open source.

## AI Disclaimer

Even though I've tried to remove as much AI Code as possible, there is still some slop left. I've removed an importer feature that was made especially for first person adventures as the devs of those games tend to have a certain naming convention for their images (eg. P1N.png - Position 1 North). But this importer was fully vibecoded, so I've removed it again.
I remember that I've made some bug fixes with AI and there are 2 features in the codebase that were also implemented by AI, but heavily reviewed by me:

1. Redesign (I've reordered the UI, especially the settings view)
2. "Topic-Links", a feature that's inspired by Morrowinds topic system. I needed that as a rough PoC for another project (the one where I used ANgin as dialogue system...)

**To be clear: It wasn't planned from the beginning that this Godot addon will be free and open source someday. It's a rather recent decision. I've worked for about 1-1.5 years on this addon (almost every day) and probably 80%+ of the code was hand-written.**

## 🚀 Getting started

1. Copy `addons/angin` into your Godot project.
2. *Project → Project Settings → Plugins* → enable **ANgin**.
3. You probably need to restart Godot now as 981246 errors pop-up, which is expected (I didn't knew how Godot handles adding classes to the ClassDB until it was to late, sorry. And yes, I wish I would've implemented something like the subsystems similar to [Dialogic](https://github.com/dialogic-godot/dialogic) for example... but sadly I didn't)
4. Create an `ANginGameDefinition` resource and start charting your adventure.

## Future of ANgin (Godot Addon)

I actually don't plan to maintain this any longer as the interest in this project declined over time and I struggle to find testers. That's why I hope that someone finds this and actually has interest in a project like this. If someone wants to "do something" out of this (the code is probably a mess, I know...), feel free to do so.
If you have questions, feel free to ask me! Otherwise, it's probably not worth it to add Issues or whatever or try to contact me as I'll most likely won't have the time to take care of it. Try to improve ANgin by any means and I'm more than willing to review your PR if the result is a better product :)!

## ✨ Meet ANgin#

<a href="https://store.steampowered.com/app/5696810/">
  <img width="920" height="430" alt="anginsharp" src="https://github.com/user-attachments/assets/afe0a104-4e88-4671-af19-0652b30e7876" />
</a>

**ANgin#** is the new standalone variant: a dedicated adventure editor with its own separate player, no engine setup required.
Same logo, same spirit, built from the ground up in C#/.NET for Desktop, Browser and all other kinds of platforms.

- Visual story graph, rooms with hotspots, characters and decks (for storylets)
- Localization built in, export to a playable game
- Windows & Linux

<p>
  <a href="https://store.steampowered.com/app/5696810/"><img src="https://img.shields.io/badge/Wishlist%20on-Steam-FFC247?style=for-the-badge&logo=steam&logoColor=FFC247&labelColor=1A1816" alt="Wishlist ANgin# on Steam"></a>
</p>

<br clear="right">

<p align="center">
  <img width="616" height="240" alt="anginsharp-graph" src="https://github.com/user-attachments/assets/713a6a69-12bf-469a-b7be-0b8907315dd9" />
</p>

## 🔗 Links

[Website](https://angin.tools) · [Ko-fi](https://ko-fi.com/paragrimm) · [ANgin# on Steam](https://store.steampowered.com/app/5696810/)

<p align="center"><sub>Made with 💛 for adventure makers and adventurers alike · <a href="LICENSE">MIT License</a></sub></p>
