"
I put the nodes of a level from left to right, in level order, starting a new row when the next node would make the current row wider than `maximumWidth`. Nodes of a row are aligned on their top, center or bottom (`alignment`). See `LmLayout` for what all layouts share.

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
	- `horizontalGap` (10): space between two nodes of a row.
	- `verticalGap` (10): space between two rows.
	`gap:` sets both.
	- `maximumWidth` (400): width a row may not exceed, unless it holds a single node.
	- `alignment` (`#start`): where a node lower than its row goes, `#start` (top), `#center` or `#end` (bottom).
3. I keep no state between two calls of `place:`.

## Implementation Notes

1. **Rows** (`rowsOf:`): a pass keeps the position x of the next node. A node that is not first in its row and whose right side would pass `maximumWidth` starts a new row, and x goes back to 0; x then advances by the node width plus `horizontalGap`. The pass is greedy: rows are filled as much as possible and never balanced afterwards.
2. **Placement** (`place:`): each row is as tall as its tallest node and starts `verticalGap` below the previous one; a node is at its x, moved down in its row as `alignment` says (`LmLayout>>offsetOf:in:aligned:`).

Costs: two passes over the nodes, linear.

## Invariants and Assumptions

- Nodes never overlap; every row but a row holding a single node fits in `maximumWidth`.
"
Class {
	#name : 'LmFlowLayout',
	#superclass : 'LmLayout',
	#instVars : [
		'maximumWidth',
		'alignment',
		'horizontalGap',
		'verticalGap'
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

{ #category : 'instances' }
LmFlowLayout class >> instanceSpacedRows [
	"Rows of at most 300 wide, nodes close together in a row, rows far apart."

	<sampleInstance>
	^ self new
		  maximumWidth: 300;
		  horizontalGap: 4;
		  verticalGap: 30;
		  yourself
]

{ #category : 'describing' }
LmFlowLayout class >> layoutName [

	^ 'Flow'
]

{ #category : 'describing' }
LmFlowLayout class >> parametersOn: aBuilder [

	super parametersOn: aBuilder.
	(aBuilder number: #horizontalGap)
		label: 'Horizontal gap';
		default: 10;
		minimum: 0;
		help: 'Space between two nodes of a row.'.
	(aBuilder number: #verticalGap)
		label: 'Vertical gap';
		default: 10;
		minimum: 0;
		help: 'Space between two rows.'.
	(aBuilder number: #maximumWidth)
		label: 'Maximum width';
		default: 400;
		minimum: 0;
		help: 'A row is wrapped before it gets wider than this; a node wider than this gets a row of its own.'.
	(aBuilder choice: #alignment)
		label: 'Alignment';
		choices: #( #start #center #end );
		default: #start;
		help: 'Where a node lower than its row goes: top, center or bottom.'
]

{ #category : 'describing' }
LmFlowLayout class >> usesEdges [

	^ false
]

{ #category : 'accessing' }
LmFlowLayout >> alignment [

	^ alignment
]

{ #category : 'accessing' }
LmFlowLayout >> alignment: aSymbol [

	alignment := aSymbol
]

{ #category : 'accessing' }
LmFlowLayout >> gap: aNumber [
	"Use aNumber as the space between two nodes of a row and between two rows."

	horizontalGap := aNumber.
	verticalGap := aNumber
]

{ #category : 'accessing' }
LmFlowLayout >> horizontalGap [

	^ horizontalGap
]

{ #category : 'accessing' }
LmFlowLayout >> horizontalGap: aNumber [

	horizontalGap := aNumber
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
	"Fill rows from left to right, wrapping before maximumWidth; nodes are aligned in their row as alignment says."

	| placement y |
	placement := LmPlacement on: aLevel.
	y := 0.
	(self rowsOf: aLevel) do: [ :row |
		| x height |
		x := 0.
		height := row inject: 0 into: [ :max :each | max max: (aLevel extentOf: each) y ].
		row do: [ :each |
			| extent |
			extent := aLevel extentOf: each.
			placement at: each put: x @ (y + (self offsetOf: extent y in: height aligned: alignment)).
			x := x + extent x + horizontalGap ].
		y := y + height + verticalGap ].
	^ placement
]

{ #category : 'private' }
LmFlowLayout >> rowsOf: aLevel [
	"Answer the nodes of aLevel cut into rows: a row ends before a node that would make it wider than maximumWidth, and holds at least one node."

	| rows row x |
	rows := OrderedCollection new.
	row := OrderedCollection new.
	x := 0.
	aLevel nodes do: [ :each |
		| width |
		width := (aLevel extentOf: each) x.
		(row isNotEmpty and: [ x + width > maximumWidth ]) ifTrue: [
			rows add: row.
			row := OrderedCollection new.
			x := 0 ].
		row add: each.
		x := x + width + horizontalGap ].
	row ifNotEmpty: [ rows add: row ].
	^ rows
]

{ #category : 'accessing' }
LmFlowLayout >> verticalGap [

	^ verticalGap
]

{ #category : 'accessing' }
LmFlowLayout >> verticalGap: aNumber [

	verticalGap := aNumber
]
