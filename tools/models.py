import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
import characters,sculpt
characters.build()
if 'cast' not in sys.argv:
    import props
    props.build()
    import expedition
    expedition.build()
sculpt.export()
