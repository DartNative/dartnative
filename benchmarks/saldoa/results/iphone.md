# iPhone 16 Pro, release builds, medians of three rounds

The benchmark's own iPhone harness, as its author wrote it (`iphone.jsonl`).

| Test | DartNative | Flutter | NSH (Rust) | React Native |
| --- | ---: | ---: | ---: | ---: |
| Cold start, ms | 140 | 165 | 159 | 159 |
| CPU per eye tap, ms | 33.4 | 29.2 | 45.6 | 80.4 |
| CPU per filter chip tap, ms | 58.0 | 32.5 | 72.7 | 93.7 |
| CPU per fling, ms | 431 | 641 | 301 | 749 |
| Memory on Home, MB | 27.9 | 119.9 | 21.4 | 31.9 |
| Memory after the flings, MB | 38.9 | 166.3 | 27.1 | 79.7 |
| Peak memory, MB | 43.1 | 197.6 | 29.0 | 80.1 |
| Rounds | 3 | 3 | 3 | 3 |
