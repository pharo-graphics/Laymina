"
I put the nodes of a level from left to right, in level order, starting a new row when the next node would make the current row wider than `maximumWidth`. Nodes of a row are aligned on their top. See `LmLayout` for what all layouts share.

## Examples

```
LmFlowLayout exampleCollectionHierarchy
```

## Design Rationale

- **Rows are independent.** Unlike `LmGridLayout`, rows do not share column widths: nodes are packed the way words are in a paragraph, and a row is as tall as its tallest node.
- **A too wide node is not split nor shrunk:** it starts a row of its own, which is then wider than `maximumWidth`.
- Edges are ignored by the placement and drawn by the router.

## Usage

1. Users create me (`LmFlowLayout new`), set parameters and give me to a container with `LmNodeContainer>>layout:`.
2. My parameters, described by `parameters`:
	- `gap` (10): space between two nodes of a row and between two rows.
	- `maximumWidth` (400): width a row may not exceed, unless it holds a single node.
3. I keep no state between two calls of `place:`.

## Implementation Notes

A single pass (`place:`) keeps the position x of the next node, the top y of the current row and the height of the row. A node that is not first in its row and whose right side would pass `maximumWidth` starts a new row: x goes back to 0 and y moves down by the row height plus `gap`. The node is then put at x @ y, and x advances by its width plus `gap`. The pass is greedy: rows are filled as much as possible and never balanced afterwards.

Costs: one pass over the nodes, linear.

## Invariants and Assumptions

- Nodes never overlap; every row but a row holding a single node fits in `maximumWidth`.
"
Class {
	#name : 'LmFlowLayout',
	#superclass : 'LmLayout',
	#instVars : [
		'gap',
		'maximumWidth'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmFlowLayout class >> description [

	^ 'Puts the nodes from left to right, in their order, starting a new row when the current one would get wider than the maximum width.'
]

{ #category : 'instances' }
LmFlowLayout class >> instanceNarrow [
	"A flow wrapping rows at 200."

	<sampleInstance>
	^ self new
		  maximumWidth: 200;
		  yourself
]

{ #category : 'describing' }
LmFlowLayout class >> layoutName [

	^ 'Flow'
]

{ #category : 'describing' }
LmFlowLayout class >> parameters [

	^ super parameters , {
		  ((LmParameter number: #gap)
			   label: 'Gap';
			   default: 10;
			   minimum: 0;
			   help: 'Space between two nodes of a row and between two rows.';
			   yourself).
		  ((LmParameter number: #maximumWidth)
			   label: 'Maximum width';
			   default: 400;
			   minimum: 0;
			   help: 'A row is wrapped before it gets wider than this; a node wider than this gets a row of its own.';
			   yourself) }
]

{ #category : 'accessing' }
LmFlowLayout >> gap [

	^ gap
]

{ #category : 'accessing' }
LmFlowLayout >> gap: aNumber [

	gap := aNumber
]

{ #category : 'accessing' }
LmFlowLayout >> maximumWidth [

	^ maximumWidth
]

{ #category : 'accessing' }
LmFlowLayout >> maximumWidth: aNumber [

	maximumWidth := aNumber
]

{ #category : 'placing' }
LmFlowLayout >> place: aLevel [
	"Nodes of a row are top aligned."

	| placement x y rowHeight |
	placement := LmPlacement on: aLevel.
	x := 0.
	y := 0.
	rowHeight := 0.
	aLevel nodes do: [ :each |
		| extent |
		extent := aLevel extentOf: each.
		(x > 0 and: [ x + extent x > maximumWidth ]) ifTrue: [
			x := 0.
			y := y + rowHeight + gap.
			rowHeight := 0 ].
		placement at: each put: x @ y.
		x := x + extent x + gap.
		rowHeight := rowHeight max: extent y ].
	^ placement
]
