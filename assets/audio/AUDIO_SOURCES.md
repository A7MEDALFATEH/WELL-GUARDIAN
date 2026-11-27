# Audio sources

WELL GUARDIAN includes 22 original lines of Oily narration in English and Arabic, five adaptive music loops, and 19 individual sound effects. Aqua and Sandy communicate through their poses and reactions. All playable audio is packaged with the game.

The narration uses locally generated Piper speech. The recordings use the stage dialogue in `scripts/gameplay/stages.gd` and per-stage pitch and pacing. The synthesizer and model weights are only used when regenerating the recordings.

- **English** uses the Piper Joe voice, tagged `en_US-joe-medium`. Its model card lists a CC0 dataset and a CC0 Flemish base voice. [Joe model card](https://huggingface.co/rhasspy/piper-voices/blob/main/en/en_US/joe/medium/MODEL_CARD)
- **Arabic** uses the Piper Kareem voice, tagged `ar_JO-kareem-medium`. Its model card identifies the Arabic training project and the Lessac base voice. [Kareem model card](https://huggingface.co/rhasspy/piper-voices/blob/main/ar/ar_JO/kareem/medium/MODEL_CARD)
- The Piper voice collection declares the MIT license. Its individual model cards provide the provenance of each training dataset. [Piper voice collection](https://huggingface.co/rhasspy/piper-voices)
- The environmental effects, chimes, musical arrangements and score are original procedural synthesis. Their source generator is included alongside the audio.

## Regenerate recordings

Install Python and [Piper 1.8 or later](https://github.com/OHF-Voice/piper1-gpl). Install FFmpeg with the `rubberband` filter and `libvorbis` encoder. Save both `.onnx` models and their corresponding `.onnx.json` files in a local model folder. Run the generator from the project directory.

```sh
python assets/audio/generate_voice.py /path/to/models
```

## Regenerate the score and effects

The music and effects generator uses Python, NumPy, SciPy and FFmpeg with `libvorbis`.

```sh
python assets/audio/generate_sound.py
```
