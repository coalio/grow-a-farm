// Free Roblox Creator Store effects from Pro Sound Effects. One player per
// cue bounds overlapping audio, even on a full swipe across many plants.
export function harvestSounds() {
  const output = new Instance("AudioDeviceOutput");
  output.Name = "HarvestAudio";
  output.Player = game.GetService("Players").LocalPlayer;
  output.Parent = game.GetService("SoundService");
  function cue(id: string, volume: number, speed: number) {
    const player = new Instance("AudioPlayer");
    player.Asset = `rbxassetid://${id}`;
    player.Volume = volume;
    player.PlaybackSpeed = speed;
    player.Parent = output;
    const wire = new Instance("Wire");
    wire.SourceInstance = player;
    wire.TargetInstance = output;
    wire.Parent = player;
    return () => {
      if (!player.IsReady) return;
      player.TimePosition = 0;
      player.Play();
    };
  }
  return {
    cut: cue("9114518070", 0.22, 1.25),
    drop: cue("9120871244", 0.32, 1.3),
    destroy: () => output.Destroy(),
  };
}
