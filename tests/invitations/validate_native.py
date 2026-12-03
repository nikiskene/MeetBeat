"""Parse native Swift syntax and verify Xcode registration; not an SDK typecheck."""
from pathlib import Path
import re
import subprocess
from tree_sitter import Language, Parser
import tree_sitter_swift
root = Path(__file__).resolve().parents[2]
parser = Parser(Language(tree_sitter_swift.language()))
project = (root / 'ios/BEAT.xcodeproj/project.pbxproj').read_text()
errors = []
changed = subprocess.check_output(['git', 'diff', 'main', '--name-only'], cwd=root, text=True).splitlines()
files = sorted({root / name for name in changed if name.endswith('.swift')} |
               set((root / 'ios/BEAT/Features/Invitations').glob('*.swift')))
for path in files:
    source = path.read_bytes()
    tree = parser.parse(source)
    if tree.root_node.has_error:
        def visit(node):
            if node.type == 'ERROR' or node.is_missing:
                errors.append(f'{path.name}:{node.start_point.row+1}: {node.type}')
            for child in node.children:
                visit(child)
        visit(tree.root_node)
    assert len(source.splitlines()) <= 200, path
    assert f'/* {path.name} in Sources */' in project, path
# Every Xcode object reference should have a definition.
known = set(re.findall(r'^\s*([A-F0-9]{24}) /\*.*?\*/ =', project, re.M))
references = set(re.findall(r'([A-F0-9]{24}) /\*', project))
assert not references-known, references-known
assert not errors, '\n'.join(errors)
print(f'{len(files)} Swift files parsed; Xcode references and 200-line limits passed.')
