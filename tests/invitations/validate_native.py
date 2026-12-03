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
        try:
            baseline = subprocess.check_output(['git', 'show', f'main:{path.relative_to(root)}'], cwd=root, stderr=subprocess.DEVNULL)
        except subprocess.CalledProcessError:
            baseline = b''
        baseline_tree = parser.parse(baseline)
        known_errors = []
        def collect(node):
            if node.type == 'ERROR' or node.is_missing:
                known_errors.append((node.type, baseline[node.start_byte:node.end_byte]))
            for child in node.children:
                collect(child)
        collect(baseline_tree.root_node)
        def visit(node):
            if node.type == 'ERROR' or node.is_missing:
                signature = (node.type, source[node.start_byte:node.end_byte])
                if signature in known_errors:
                    known_errors.remove(signature)
                else:
                    errors.append(f'{path.name}:{node.start_point.row+1}: {node.type}')
            for child in node.children:
                visit(child)
        visit(tree.root_node)
    assert len(source.splitlines()) <= 200, path
    if 'BEATUITests' in path.parts:
        assert 'path: BEATUITests' in (root / 'ios/project.yml').read_text()
    else:
        assert f'/* {path.name} in Sources */' in project, path
# Every Xcode object reference should have a definition.
known = set(re.findall(r'^\s*([A-F0-9]{24}) /\*.*?\*/ =', project, re.M))
references = set(re.findall(r'([A-F0-9]{24}) /\*', project))
assert not references-known, references-known
assert not errors, '\n'.join(errors)
print(f'{len(files)} Swift files checked for new parser errors; Xcode references and 200-line limits passed.')
