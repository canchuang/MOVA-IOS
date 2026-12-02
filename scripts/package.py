#!/usr/bin/env python3
from pathlib import Path
from zipfile import ZipFile,ZIP_DEFLATED
root=Path(__file__).resolve().parents[1]
with ZipFile(root/'MOVA-SwiftUI.zip','w',ZIP_DEFLATED) as z:
 for file in sorted((root/'MOVA.swiftpm').rglob('*')):
  if file.is_file() and not any(p in ['.build','xcuserdata'] for p in file.parts):z.write(file,file.relative_to(root))
print((root/'MOVA-SwiftUI.zip').stat().st_size,'bytes')
