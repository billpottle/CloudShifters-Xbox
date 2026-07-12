# CloudShifters-Xbox
Project Spark Files for the CloudShifters game

The CloudShifters game was made to run on Project Spark, which made it available for free to Xbox One users as well as Windows 10 users. 
Microsoft picked it as one of the top games for the platform, and featured it on the home screen for the app. The game was comissioned for the Cloud Lands Saga Books (https://www.amazon.com/Cloud-Shifters-Lands-Saga-Book-ebook/dp/B0746D8WFY) and players could win various real world prizes, such as the ability to name a character in future books in the series. 

The game is a zelda-type fighting, puzzle RPG with about 90 minutes of total gameplay.  You can see a video playthrough at (https://www.youtube.com/watch?v=hP47fWrTeB8). The game features saves, jumping through worlds, custom art, a level system, magic, various weapons, etc. 

The game consists of 4 levels

1. GLADE - Get help from your friend Lep, explore your home town and the surrounding forests, and finally defeat the bully Gregor who is blocking the path to school. 

2. GLADE HIGH SCHOOL - Earn your wings by completing a set of challenges (finding rats, collecting dragon eggs, several battles, a puzzle platformer, a maze,etc) and defeating a dragon.

3. GLADE ATTACKED - With your pet dragon Gur, come home to find your village attacked by several potent foes. Earn extra experience in the Monster Arena, and then take on Cypher and his flying gine which grant periodic invincibility.

4. TIBERIUS'S PALACE - Solve the puzzles, avoid the gaze of the eyes, and infiltrate the palace of the leader of the Tlalocs until you come face to face with Tiberius himself. 

Unfotunately, Microsoft shut down the servers for Project Spark in Aug 2016. If you ever had Project Spark installed for Windows 10, you can download these level files from here or from sparkshare.ch and play the game. It is not currently possible to install Project Spark if your Microsoft account didn't previously download it. 

![Level2](https://github.com/billpottle/CloudShifters-Xbox/blob/master/Screen1.jpg)
![Weapons Guide](https://github.com/billpottle/CloudShifters-Xbox/blob/master/Weapons%20guide.jpg)

## Open remake development

This repository now also contains the beginning of a wholly new Cloud Shifters
game built with open formats. The four Project Spark files are treated as source
regions for one coherent campaign rather than four separate player-facing
levels.

The remake targets Godot 4.7 with GDScript and the Compatibility renderer so the
same gameplay can ship as native desktop builds and a web/PWA build. Original
Project Spark binaries and media remain under the ignored `external assets/`
directory and are used only as preservation references.

Generate the open source-data manifest:

```sh
python3 tools/project_spark_extract.py \
  --archive "external assets/Project Spark.7z" \
  --output game/data/source/source_manifest.json \
  182738051.lvl 152759218.lvl 153744148.lvl 154329093.lvl
```

Run the extractor tests:

```sh
python3 -m unittest discover -s tests -v
```

Run the Godot smoke test with a Godot 4.7 executable:

```sh
godot --headless --path game -- --smoke-test
```

See [docs/architecture.md](docs/architecture.md) for the unified-world and open
content design.
