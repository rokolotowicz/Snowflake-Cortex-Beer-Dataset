"""
combine_beers.py
----------------
Combines 603 paginated JSON files from the Beer Dataset into a single
all_beers.json file for upload to Snowflake.

Each file is a paginated API response with structure:
{
    "currentPage": 1,
    "numberOfPages": 603,
    "totalResults": 30140,
    "data": [ { beer }, { beer }, ... ],
    "status": "success"
}

Usage (inside Docker container):
    docker run -it --name beer-poc -v $(pwd):/workspace python:3.11-slim bash
    cd /workspace/beer-dataset
    python ../combine_beers.py
"""

import json
import glob

all_beers = []
skipped = 0
files = sorted(glob.glob('beer-database/*.json'))

print(f"Found {len(files)} JSON files...")

for filepath in files:
    with open(filepath, 'r', encoding='utf-8') as f:
        try:
            page = json.load(f)
            beers = page.get('data', [])
            if isinstance(beers, list):
                all_beers.extend(beers)
            else:
                all_beers.append(beers)
        except json.JSONDecodeError:
            print(f"  Skipping malformed file: {filepath}")
            skipped += 1

print(f"Total files processed : {len(files)}")
print(f"Total beer records    : {len(all_beers)}")
print(f"Files skipped         : {skipped}")

output_path = 'all_beers.json'
with open(output_path, 'w', encoding='utf-8') as f:
    json.dump(all_beers, f)

print(f"Done! Saved to: {output_path}")
