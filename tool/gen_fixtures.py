#!/usr/bin/env python3
"""Generates the test fixtures from the cases of lichess-puzzler's tagger/test.py.

test/fixtures/lines.json: for every case, the line in UCI and SAN, the final FEN
computed by python-chess, and the tags emitted by the original cook.py. Each case is
followed by its mirror image (id ending in "~m": colors swapped, board flipped
vertically), which has the other side as pov.

test/fixtures/facts.json: for every position reached by those lines and every
piece on it, what the original util.py computes (is_defended, is_in_bad_spot,
can_be_taken_by_lower_piece, attacked_opponent_squares, is_trapped) and python-chess
(pin, pseudo-legal moves). Squares are 0..63 with a1 = 0 and h8 = 63. Entries that
do not apply are null: the bad-spot facts for kings, the pseudo-legal targets of
pieces that are not on the move and of kings (castling is not modeled).
Each position also has "legalMoves", the legal move count (promotions counted separately).
Row: [square, defended, takenByLower, badSpot, attackedOpponentSquares, pinRay, pseudoLegal, trapped].

Usage:
  git clone https://github.com/ornicar/lichess-puzzler.git
  pip download chess --no-deps --no-binary :all: && tar xzf chess-*.tar.gz
  python3 tool/gen_fixtures.py --puzzler lichess-puzzler --chess chess-1.11.2 \
      --out test/fixtures/lines.json --facts-out test/fixtures/facts.json
"""
import argparse
import json
import os
import re
import sys

CASE = re.compile(r'make\(\s*"([^"]+)"\s*,\s*"([^"]+)"\s*,\s*"([^"]+)"\s*\)', re.S)
NO_CP = 999999998  # same cp that tagger/test.py passes to read()


def add_position(positions, util, chess, board) -> None:
    key = board.board_fen() + (" w" if board.turn else " b")
    if key in positions:
        return
    pieces = []
    for square, piece in sorted(board.piece_map().items()):
        is_king = piece.piece_type == chess.KING
        attacked = sorted(
            s for _, s in util.attacked_opponent_squares(board, square, piece.color)
        )
        pin = board.pin(piece.color, square)
        pin_ray = None if int(pin) == chess.BB_ALL else sorted(pin)
        on_move = piece.color == board.turn and not is_king
        pseudo = (
            sorted({m.to_square for m in board.pseudo_legal_moves if m.from_square == square})
            if on_move
            else None
        )
        pieces.append(
            [
                square,
                int(util.is_defended(board, piece, square)),
                None if is_king else int(util.can_be_taken_by_lower_piece(board, piece, square)),
                None if is_king else int(util.is_in_bad_spot(board, square)),
                attacked,
                pin_ray,
                pseudo,
                int(util.is_trapped(board.copy(), square)),
            ]
        )
    positions[key] = {
        "fen": board.fen(),
        "legalMoves": board.legal_moves.count(),
        "pieces": pieces,
    }


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--puzzler", required=True, help="lichess-puzzler checkout")
    parser.add_argument("--chess", help="extracted python-chess sdist, if not installed")
    parser.add_argument("--out", default="test/fixtures/lines.json")
    parser.add_argument("--facts-out", default="test/fixtures/facts.json")
    args = parser.parse_args()

    if args.chess:
        sys.path.insert(0, args.chess)
    sys.path.insert(0, os.path.join(args.puzzler, "tagger"))

    import chess
    import chess.pgn
    import cook
    import util
    from model import Puzzle

    with open(os.path.join(args.puzzler, "tagger", "test.py")) as f:
        raw_cases = CASE.findall(f.read())

    def build_case(puzzle_id, fen, ucis, with_facts):
        board = chess.Board(fen)
        sans = []
        if with_facts:
            add_position(positions, util, chess, board)
        for uci in ucis:
            move = chess.Move.from_uci(uci)
            sans.append(board.san(move))
            board.push(move)
            if with_facts:
                add_position(positions, util, chess, board)

        # Game.from_board copies the move stack, so start from a fresh board.
        node = chess.pgn.Game.from_board(chess.Board(fen))
        for uci in ucis:
            node = node.add_main_variation(chess.Move.from_uci(uci))
        puzzle = Puzzle(puzzle_id, node.game(), NO_CP)
        try:
            tags = cook.cook(puzzle)
        except Exception as e:  # keep the case; the tags are only for later stages
            tags = None
            print(f"cook failed for {puzzle_id}: {e!r}", file=sys.stderr)

        return {
            "id": puzzle_id,
            "fen": fen,
            "moves": ucis,
            "san": sans,
            "finalFen": board.fen(),
            "tags": tags,
        }

    def mirror_uci(uci):
        move = chess.Move.from_uci(uci)
        mirrored = chess.Move(
            chess.square_mirror(move.from_square),
            chess.square_mirror(move.to_square),
            move.promotion,
        )
        return mirrored.uci()

    seen = set()
    cases = []
    positions = {}
    for puzzle_id, fen, line in raw_cases:
        key = (puzzle_id, fen, line)
        if key in seen:
            continue
        seen.add(key)
        ucis = line.split(" ")
        cases.append(build_case(puzzle_id, fen, ucis, with_facts=True))

        # The same line with colors swapped and the board flipped vertically,
        # so every theme is also checked with the other side as pov.
        mirrored_fen = chess.Board(fen).mirror().fen()
        mirrored_ucis = [mirror_uci(u) for u in ucis]
        cases.append(
            build_case(puzzle_id + "~m", mirrored_fen, mirrored_ucis, with_facts=False)
        )

    os.makedirs(os.path.dirname(args.out) or ".", exist_ok=True)
    with open(args.out, "w") as f:
        json.dump({"cases": cases}, f, indent=1)
        f.write("\n")
    print(f"wrote {len(cases)} cases to {args.out}")

    with open(args.facts_out, "w") as f:
        json.dump({"positions": list(positions.values())}, f, separators=(",", ":"))
        f.write("\n")
    print(f"wrote {len(positions)} positions to {args.facts_out}")


if __name__ == "__main__":
    main()
