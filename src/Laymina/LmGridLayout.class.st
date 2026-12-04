"
I put the nodes of a level in rows and columns, in level order, row after row, each node aligned in its cell (centered by default). A column is as wide as its widest node and a row as tall as its tallest node. I am the default layout of a graph. See `LmLayout` for what all layouts share.

```
   +-----+---+--------+      level order, row after row
   |  a  | b |   c    |      a column as wide as its
   +-----+---+--------+      widest node, a row as tall
   | ddd | e |   f    |      as its tallest; each node
   |     |   |        |      aligned in its cell
   +-----+---+--------+
```

## Examples

```
LmGridLayout exampleCollectionHierarchy
```

## Design Rationale

- **Cells sized per column and per row** keep nodes of different sizes aligned without giving every cell the size of the largest node.
- **Square by default.** With `isSquare`, the number of columns is the ceiling of the square root of the number of nodes, which makes the grid about as many rows as columns whatever the count; `columns:` fixes the number of columns instead.
- Edges are ignored by the placement and drawn by the router.

## Usage

1. Users create me (`LmGridLayout new`), set parameters and give me to a container with `LmNodeContainer>>layout:`; `LmGraph>>initialize` gives me to every graph.
2. My parameters, described by `parameters`:
	- `horizontalGap` (10): space between two columns.
	- `verticalGap` (10): space between two rows.
	`gap:` sets both.
	- `columns` (4): number of columns when `isSquare` is false.
	- `isSquare` (true): compute the number of columns from the number of nodes.
	- `horizontalAlignment` (`#center`): where a node narrower than its column goes, `#start` (left), `#center` or `#end` (right).
	- `verticalAlignment` (`#center`): where a node lower than its row goes, `#start` (top), `#center` or `#end` (bottom).
3. I keep no state between two calls of `place:`.

## Implementation Notes

1. **Columns** (`columnCountFor:`): √n rounded up when square, else `columns`, kept between 1 and n.
2. **Cell sizes** (`place:`): node i (from 1) goes to column (i - 1) \\ c + 1 and row (i - 1) // c + 1; one pass records the widest node of each column and the tallest of each row.
3. **Cell starts** (`startsOf:gap:`): each column starts after the previous ones plus `horizontalGap`; each row after the previous ones plus `verticalGap`.
4. **Placement**: each node is aligned in its cell, along each axis, with `LmLayout>>offsetOf:in:aligned:`.

Costs: two passes over the nodes, linear.

- `columns:` also turns `isSquare` off. That is why `isSquare` comes after `columns` in `parameters`: `LmParameterBuilder>>applyDefaultsTo:` applies the defaults in that order and must end with `isSquare` true.

## Invariants and Assumptions

- Cells never overlap; two neighbor columns are exactly `horizontalGap` apart, two neighbor rows exactly `verticalGap`.

## Order

Cells are filled row by row in my `order`: `#given` (the order of the nodes, the default), `#degree` (most neighbors first), `#area` (largest first) or `#name` (printed models, alphabetically); ties keep the given order. `sortBlock:`, a block on two models, wins over the order; it is not a parameter, a block cannot be edited in a form.
"
Class {
	#name : 'LmGridLayout',
	#superclass : 'LmLayout',
	#instVars : [
		'columns',
		'isSquare',
		'horizontalAlignment',
		'verticalAlignment',
		'horizontalGap',
		'verticalGap',
		'order',
		'sortBlock'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmGridLayout class >> description [

	^ 'Puts the nodes in rows and columns, in their order; each column is as wide as its widest node and each row as tall as its tallest node.'
]

{ #category : 'instances' }
LmGridLayout class >> instanceThreeColumns [

	<sampleInstance>
	^ self new
		  columns: 3;
		  yourself
]

{ #category : 'instances' }
LmGridLayout class >> instanceWideColumns [
	"Three columns far apart, rows close together."

	<sampleInstance>
	^ self new
		  columns: 3;
		  horizontalGap: 40;
		  verticalGap: 4;
		  yourself
]

{ #category : 'describing' }
LmGridLayout class >> layoutName [

	^ 'Grid'
]

{ #category : 'describing' }
LmGridLayout class >> parametersOn: aBuilder [
	"The order matters: setting the columns turns isSquare off, so isSquare comes after."

	super parametersOn: aBuilder.
	(aBuilder number: #horizontalGap)
		label: 'Horizontal gap';
		default: 10;
		minimum: 0;
		help: 'Space between two columns.'.
	(aBuilder number: #verticalGap)
		label: 'Vertical gap';
		default: 10;
		minimum: 0;
		help: 'Space between two rows.'.
	(aBuilder number: #columns)
		label: 'Columns';
		default: 4;
		minimum: 1;
		help: 'Number of columns, used when Square is off.'.
	(aBuilder boolean: #isSquare)
		label: 'Square';
		default: true;
		help: 'Choose as many columns as rows (the ceiling of the square root of the node count).'.
	(aBuilder choice: #order)
		label: 'Order';
		choices: #( #given #degree #area #name );
		default: #given;
		help:
			'In which order the cells are filled: as the nodes were given, most neighbors first, largest first, or by name. A sort block set in code wins.'.
	(aBuilder choice: #horizontalAlignment)
		label: 'Horizontal alignment';
		choices: #( #start #center #end );
		default: #center;
		help: 'Where a node narrower than its column goes: left, center or right.'.
	(aBuilder choice: #verticalAlignment)
		label: 'Vertical alignment';
		choices: #( #start #center #end );
		default: #center;
		help: 'Where a node lower than its row goes: top, center or bottom.'
]

{ #category : 'describing' }
LmGridLayout class >> usesEdges [

	^ false
]

{ #category : 'placing' }
LmGridLayout >> columnCountFor: aNodeCount [
	"Answer how many columns a grid of aNodeCount nodes has."

	| count |
	count := isSquare
		         ifTrue: [ aNodeCount sqrt ceiling ]
		         ifFalse: [ columns ].
	^ (count min: aNodeCount) max: 1
]

{ #category : 'accessing' }
LmGridLayout >> columns [

	^ columns
]

{ #category : 'accessing' }
LmGridLayout >> columns: anInteger [
	"Use anInteger columns, whatever the node count."

	columns := anInteger.
	isSquare := false
]

{ #category : 'accessing' }
LmGridLayout >> gap: aNumber [
	"Use aNumber as the space between two columns and between two rows."

	horizontalGap := aNumber.
	verticalGap := aNumber
]

{ #category : 'accessing' }
LmGridLayout >> horizontalAlignment [

	^ horizontalAlignment
]

{ #category : 'accessing' }
LmGridLayout >> horizontalAlignment: aSymbol [

	horizontalAlignment := aSymbol
]

{ #category : 'accessing' }
LmGridLayout >> horizontalGap [

	^ horizontalGap
]

{ #category : 'accessing' }
LmGridLayout >> horizontalGap: aNumber [

	horizontalGap := aNumber
]

{ #category : 'initialization' }
LmGridLayout >> initialize [

	super initialize.
	horizontalGap := 10.
	verticalGap := 10.
	columns := 4.
	isSquare := true.
	horizontalAlignment := #center.
	verticalAlignment := #center
]

{ #category : 'accessing' }
LmGridLayout >> isSquare [

	^ isSquare
]

{ #category : 'accessing' }
LmGridLayout >> isSquare: aBoolean [

	isSquare := aBoolean
]

{ #category : 'accessing' }
LmGridLayout >> order [

	^ order ifNil: [ #given ]
]

{ #category : 'accessing' }
LmGridLayout >> order: aSymbol [
	"Fill the cells in this order: #given (the order of the nodes), #degree (most neighbors first), #area (largest first) or #name (the printed models, alphabetically). A sort block, when set, wins."

	order := aSymbol
]

{ #category : 'placing' }
LmGridLayout >> place: aLevel [
	"Put each node in its cell, in my order, aligned as horizontalAlignment and verticalAlignment say."

	| placement nodes columnCount widths heights lefts tops |
	placement := LmPlacement on: aLevel.
	nodes := self sortedNodesOf: aLevel.
	columnCount := self columnCountFor: nodes size.
	widths := Array new: columnCount withAll: 0.
	heights := Array new: (nodes size / columnCount) ceiling withAll: 0.
	nodes doWithIndex: [ :each :index |
		| extent column row |
		extent := aLevel extentOf: each.
		column := index - 1 \\ columnCount + 1.
		row := index - 1 // columnCount + 1.
		widths at: column put: ((widths at: column) max: extent x).
		heights at: row put: ((heights at: row) max: extent y) ].
	lefts := self startsOf: widths gap: horizontalGap.
	tops := self startsOf: heights gap: verticalGap.
	nodes doWithIndex: [ :each :index |
		| extent column row |
		extent := aLevel extentOf: each.
		column := index - 1 \\ columnCount + 1.
		row := index - 1 // columnCount + 1.
		placement at: each put: (lefts at: column) + (self offsetOf: extent x in: (widths at: column) aligned: horizontalAlignment)
			@ ((tops at: row) + (self offsetOf: extent y in: (heights at: row) aligned: verticalAlignment)) ].
	^ placement
]

{ #category : 'accessing' }
LmGridLayout >> sortBlock [

	^ sortBlock
]

{ #category : 'accessing' }
LmGridLayout >> sortBlock: aBlock [
	"Fill the cells in the order aBlock gives on two models (true when the first comes first), instead of my order."

	sortBlock := aBlock
]

{ #category : 'private' }
LmGridLayout >> sortedNodesOf: aLevel [
	"Answer the nodes of aLevel in the order their cells are filled; ties keep the order of the level."

	| nodes key |
	nodes := aLevel nodes asArray.
	sortBlock ifNotNil: [ ^ nodes sort: [ :a :b | sortBlock value: a model value: b model ] ].
	key := self order = #degree
		       ifTrue: [ [ :each | (aLevel neighborsOf: each) size negated ] ]
		       ifFalse: [
			       self order = #area
				       ifTrue: [ [ :each | (aLevel extentOf: each) x * (aLevel extentOf: each) y negated ] ]
				       ifFalse: [
					       self order = #name
						       ifTrue: [ [ :each | each model printString ] ]
						       ifFalse: [ ^ nodes ] ] ].
	^ nodes sort: [ :a :b | (key value: a) <= (key value: b) ]
]

{ #category : 'private' }
LmGridLayout >> startsOf: aSizeArray gap: aGap [
	"Answer where each cell starts, given the size of each cell and the gap between cells."

	| start |
	start := 0.
	^ aSizeArray collect: [ :each |
		  | current |
		  current := start.
		  start := start + each + aGap.
		  current ]
]

{ #category : 'accessing' }
LmGridLayout >> verticalAlignment [

	^ verticalAlignment
]

{ #category : 'accessing' }
LmGridLayout >> verticalAlignment: aSymbol [

	verticalAlignment := aSymbol
]

{ #category : 'accessing' }
LmGridLayout >> verticalGap [

	^ verticalGap
]

{ #category : 'accessing' }
LmGridLayout >> verticalGap: aNumber [

	verticalGap := aNumber
]
