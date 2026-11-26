"
I put nodes in rows and columns, in level order, each node centered in its cell. A column is as wide as its widest node, a row as tall as its tallest node. By default I choose as many columns as rows (`isSquare`); `columns:` fixes the number of columns. I am the default layout of a graph. See `LmLayout` for what all layouts share.

## Examples

```
LmGridLayout exampleCollectionHierarchy
```

## Design Rationale

- Per-column widths and per-row heights keep cells aligned with nodes of different sizes, unlike a flow.
- Edges are ignored.

## Usage

Created by users or by `LmGraph>>initialize`, used as any `LmLayout`.

## Implementation Notes

- `columns:` also turns `isSquare` off. That is why `isSquare` comes after `columns` in `parameters`: `initialize` applies the defaults in that order and must end with `isSquare` true.
"
Class {
	#name : 'LmGridLayout',
	#superclass : 'LmLayout',
	#instVars : [
		'gap',
		'columns',
		'isSquare'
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

{ #category : 'describing' }
LmGridLayout class >> layoutName [

	^ 'Grid'
]

{ #category : 'describing' }
LmGridLayout class >> parameters [
	"The order matters: setting the columns turns isSquare off, so isSquare comes after."

	^ super parameters , {
		  ((LmParameter number: #gap)
			   label: 'Gap';
			   default: 10;
			   minimum: 0;
			   help: 'Space between two rows and between two columns.';
			   yourself).
		  ((LmParameter number: #columns)
			   label: 'Columns';
			   default: 4;
			   minimum: 1;
			   help: 'Number of columns, used when Square is off.';
			   yourself).
		  ((LmParameter boolean: #isSquare)
			   label: 'Square';
			   default: true;
			   help: 'Choose as many columns as rows (the ceiling of the square root of the node count).';
			   yourself) }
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
LmGridLayout >> gap [

	^ gap
]

{ #category : 'accessing' }
LmGridLayout >> gap: aNumber [

	gap := aNumber
]

{ #category : 'accessing' }
LmGridLayout >> isSquare [

	^ isSquare
]

{ #category : 'accessing' }
LmGridLayout >> isSquare: aBoolean [

	isSquare := aBoolean
]

{ #category : 'placing' }
LmGridLayout >> place: aLevel [
	"Center each node in its cell."

	| placement nodes columnCount widths heights lefts tops |
	placement := LmPlacement on: aLevel.
	nodes := aLevel nodes.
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
	lefts := self startsOf: widths.
	tops := self startsOf: heights.
	nodes doWithIndex: [ :each :index |
		| column row |
		column := index - 1 \\ columnCount + 1.
		row := index - 1 // columnCount + 1.
		placement centerAt: each put: (lefts at: column) + ((widths at: column) / 2) @ ((tops at: row) + ((heights at: row) / 2)) ].
	^ placement
]

{ #category : 'private' }
LmGridLayout >> startsOf: aSizeArray [
	"Answer where each cell starts, given the size of each cell and the gap between cells."

	| start |
	start := 0.
	^ aSizeArray collect: [ :each |
		  | current |
		  current := start.
		  start := start + each + gap.
		  current ]
]
