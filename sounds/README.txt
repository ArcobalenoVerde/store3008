SOUND EFFECTS - put your audio files in this folder.

Use .ogg if you can (smallest and best on Android). .wav and .mp3 work too.
Name each file exactly like this (any missing one is just skipped, add them whenever):

  day_1  day_2  day_3  day_4  day_5  day_6  day_7
        plays each morning, one per day of the week. Day 5 is the hunt day.
  morning
        used for any day that has no day_N file 
  night
        plays when night falls
  hunt_start
        plays when the employees start hunting you (every night and on the hunt day)
  employee
        your mp3 of an employee talking to you. Plays from the nearest hunting employee when one is
        within 22 m (louder as it gets closer, comes from its direction), then repeats after a short pause
  hit
        plays when an employee hits you
  hunt_end
        plays when the hunt is over

Example: sounds/day_1.ogg, sounds/hunt_start.ogg

After adding files, push to GitHub as usual. The Android build imports them automatically.
Open the Godot editor once if you want to hear them in the editor.
Volumes (dB) and the employee voice range and pause are at the top of sfx.gd.

  footstep_1 .. footstep_4   (used by the player) single steps, played one per stride; faster when you run

  blood_night
        the BLOOD NIGHT music (the night of day 5, when every employee swarms you). Loops until the morning.
        If it is missing, hunt_start plays instead.
