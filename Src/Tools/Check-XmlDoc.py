"""Sprawdza XMLDoc własnych jednostek PAS, bez bibliotek Vendor i Common."""

import argparse
import collections
import json
from pathlib import Path
import re
import sys
import xml.etree.ElementTree as ET


def parameters(signature):
    """Odczytuje nazwy formalnych parametrów deklaracji Delphi."""
    opening, closing = ('[', ']') if re.match(r'(?i)property\b', signature) else ('(', ')')
    if opening not in signature:
        return []
    body = signature.split(opening, 1)[1].split(closing, 1)[0]
    names = []
    for group in body.split(';'):
        declaration = group.split(':', 1)[0]
        declaration = re.sub(r'(?i)^\s*(const|var|out)\s+', '', declaration)
        if re.fullmatch(r'\s*\w+(?:\s*,\s*\w+)*\s*', declaration):
            names.extend(name.strip() for name in declaration.split(','))
    return names


def tokens(source):
    """Pomija komentarze i odstępy, zachowując literały oraz dyrektywy kompilatora."""
    lexer = re.compile(r"'(?:(?:'')|[^'])*'|//[^\r\n]*|\{[^}]*\}|\(\*.*?\*\)|\w+|[^\s\ufeff]", re.S)
    result = []
    for match in lexer.finditer(source):
        token = match.group()
        if token.startswith('//'):
            continue
        if token.startswith(('{', '(*')):
            if not re.match(r'^(?:\{|\(\*)\s*\$', token):
                continue
            token = re.sub(r'\s+', '', token).lower()
        elif not token.startswith("'"):
            token = token.lower()
        result.append(token)
    return result


def check(path, source):
    """Waliduje XML, powiązania parametrów i pokrycie deklaracji interface."""
    errors, counts = [], collections.Counter()
    interface = False
    pending = []
    start = 0
    for number, line in enumerate(source.splitlines(), 1):
        text = line.strip().lstrip('\ufeff')
        if text.startswith('///'):
            if not pending:
                start = number
            pending.append(text[3:].strip())
            continue
        if not text:
            # Profil formattera rozdziela część bloków i deklaracji pustym wierszem.
            continue
        if text.lower() == 'interface':
            interface = True
        elif text.lower() == 'implementation':
            interface = False
        declaration = re.sub(r'^\[\w+\]\s*', '', text)
        method = re.match(r'(?i)^(?:class\s+)?(procedure|function|constructor|destructor)\b', declaration)
        event = re.match(r'(?i)^\w+\s*=\s*(procedure|function)\b', declaration)
        symbol = re.match(r'(?i)^(?:unit\b|property\b|\w+\s*=\s*(?:class|record|array|tarray|procedure|function|\(|$)|(?:class var\s+)?\w+(?:\s*,\s*\w+)*\s*:[^;]+;)', declaration)
        if pending:
            try:
                root = ET.fromstring('<doc>' + '\n'.join(pending) + '</doc>')
                summaries = root.findall('summary')
                if len(summaries) != 1 or not ''.join(summaries[0].itertext()).strip():
                    errors.append(f'{start}: wymagane jedno niepuste summary')
                for element in root.iter():
                    counts[element.tag] += 1
                if method or event or declaration.lower().startswith('property '):
                    expected = parameters(declaration)
                    actual = [element.get('name') for element in root.findall('param')]
                    if actual != expected:
                        errors.append(f'{start}: parametry XMLDoc {actual} zamiast {expected}')
                    if (method or event) and (method or event)[1].lower() == 'function' and len(root.findall('returns')) != 1:
                        errors.append(f'{start}: funkcja wymaga jednego returns')
                    if declaration.lower().startswith('property ') and len(root.findall('value')) != 1:
                        errors.append(f'{start}: właściwość wymaga jednego value')
                for element in root.findall('paramref') + root.findall('.//paramref'):
                    if element.get('name') not in parameters(declaration):
                        errors.append(f'{start}: nieznany parametr w paramref')
            except ET.ParseError as error:
                errors.append(f'{start}: niepoprawny XML: {error}')
            pending = []
        elif interface and (method or symbol):
            errors.append(f'{number}: brak XMLDoc: {declaration}')
    if pending:
        errors.append(f'{start}: osierocony XMLDoc na końcu pliku')
    return [f'{path}:{error}' for error in errors], counts


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--baseline', type=Path, help='Migawka JSON do kontroli niezmienności kodu wykonywalnego.')
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[2]
    baseline = json.loads(args.baseline.read_text(encoding='utf-8')) if args.baseline else {}
    failures, totals = [], collections.Counter()
    files = sorted(path for path in (root / 'Src').rglob('*.pas') if not {'vendor', 'common'} & {part.lower() for part in path.parts})
    for path in files:
        source = path.read_text(encoding='utf-8')
        errors, counts = check(path.relative_to(root), source)
        failures.extend(errors)
        totals.update(counts)
        if baseline:
            relative = str(path.relative_to(root))
            previous = baseline.get(relative, baseline.get(relative.replace('\\', '/')))
            if previous is None or tokens(previous) != tokens(source):
                failures.append(f'{relative}: zmiana tokenów kodu względem migawki')
    if failures:
        print('\n'.join(failures), file=sys.stderr)
        return 1
    print(f'XMLDoc: {len(files)} plików PAS, {totals["summary"]} opisów, {totals["param"]} parametrów; walidacja poprawna.')
    if baseline:
        print('Tokeny kodu wykonywalnego i dyrektywy kompilatora bez zmian.')
    return 0


if __name__ == '__main__':
    sys.exit(main())
