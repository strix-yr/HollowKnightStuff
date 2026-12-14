# Yi practice lab

Open lab.tscn and press F6. A/D move, W jumps, Shift dashes, left click attacks, and right click or K parries.
Press E at the green module, T near either purple teleport pad, and F3 for the live inspector.
Walk into the gold coins to pick them up.

## Exam practice

- Open player.gd and find jump(). Change jump_speed, test it, then explain why vertical velocity is negative.
- Open lab.gd and find collect_coins(). Explain the distance check, why the coin gets removed, and where the score increases.
- Read use_teleport_pad(). The code switches the player position between the two pads and clears velocity. Try adding a different destination.
- Select Player > Visual > Sprite Frames. The source animations are available to preview. The lab plays a small set via player.gd. To try another one, use its exact name with visual.play().

The sheets keep the source frame order and are sized for the lab. Playback speeds are practice values.

## Combat practice

Tap left click for a three-hit combo on the ground or a two-hit combo in the air. Click during a dash for a dash slash, while holding toward a wall for a wall slash, or while holding S in midair for a pogo. It bounces when the strike connects with the dummy directly below Yi.
R heals one HP when grounded and missing health. You have two heals per life. Backspace respawns.
Press G near the dummy to toggle sparring. It lights up before swinging. Parrying the swing triggers a counter.

In player.gd, follow start_normal_attack() to see how a sequence advances.
Compare action_left with parry_recovery in receive_sparring_hit() to see how the parry window differs from recovery.

A successful air parry restores your air dash and double jump. During sparring, orange signals a normal swing. Purple signals a heavy swing. Hold parry on the ground for about a third of a second and release near the end of the warning bar. The release opens a 0.22-second guard window.

### Parry and hit effects
Use a tap parry against orange swings. A precise parry counters, while an early one can glance and leave temporary guard strain.
Purple swings call for a charged guard. Hold parry on the ground and release when the charged guard is ready.
Green swings can be interrupted with a timed air parry to bounce off the target. The charged guard can also stop them.
Slash effects start on their assigned animation frame.

### Reference pass

The source pack separates the talisman dash under FooAttackInitDash. In the lab, parries give Qi. Press F near a target to spend one Qi and dash through it. Contact attaches the mark. Press F again before it expires to detonate it. The green drill can now be interrupted during its warning. Sword damage and slash effects share a contact frame on each swing. These are lab timings and a simplified talisman exercise.
