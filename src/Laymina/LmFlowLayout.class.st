"
I put the nodes of a level in lines, in level order: rows filled from left to right and stacked downward, or columns filled from top to bottom and stacked rightward (`direction`). A line is wrapped after `nodesPerLine` nodes when it is positive (cells), otherwise before the next node would make it longer than `maximumLength`. Nodes are aligned across their line (`alignment`). See `LmLayout` for what all layouts share.

## Examples

```
LmFlowLayout exampleCollectionHierarchy.
LmBlocGraphBuilder exampleCells.
LmBlocGraphBuilder exampleColumns
```

## Design Rationale

- **Lines are independent.** Unlike `LmGridLayout`, lines do not share cell sizes: nodes are packed the way words are in a paragraph, and a line is as thick as its thickest node.
- **One layout for Roassal's four.** Roassal has a flow (rows wrapped at a width), a horizontal flow (columns wrapped at a height), a cell layout (rows of a fixed count) and a vertical cell layout (columns of a fixed count). They differ only by the axis and by the wrapping rule, so I take both as parameters: `direction` and `nodesPerLine`. The placement is written once along and across a line (`lengthOf:`, `thicknessOf:`, `pointAlong:across:`).
- **Gaps keep their screen meaning.** `horizontalGap` is always horizontal: between two nodes of a row, or between two columns; `verticalGap` likewise. Turning rows into columns therefore does not swap the gaps a user set.
- **A too long node is not split nor shrunk:** it starts a line of its own, which is then longer than `maximumLength`.
- Edges are ignored by the placement and drawn by the router.

## Usage

1. Users create me (`LmFlowLayout new`), set parameters and give me to a container with `LmNodeContainer>>layout:`; `LmComponentsLayout` uses me by default to arrange its components.
2. My parameters, described by `parameters`:
	- `direction` (`#rows`): `#rows` or `#columns`.
	- `horizontalGap` (10) and `verticalGap` (10): space between nodes and lines, in screen directions. `gap:` sets both.
	- `maximumLength` (400): width of a row or height of a column a line may not exceed, unless it holds a single node. Unused when `nodesPerLine` is positive.
	- `nodesPerLine` (0): when positive, the number of nodes of every line but the last.
	- `alignment` (`#start`): where a node thinner than its line goes, `#start` (top of a row, left of a column), `#center` or `#end`.
3. I keep no state between two calls of `place:`. `maximumWidth:` is the deprecated name of `maximumLength:`.

## Implementation Notes

1. **Lines** (`linesOf:`): a pass keeps the length of the current line. A node that is not first in its line starts a new one when `wraps:before:` says so: the line holds `nodesPerLine` nodes already, or the node would end past `maximumLength`. The pass is greedy: lines are filled as much as possible and never balanced afterwards.
2. **Placement** (`place:`): each line is as thick as its thickest node and starts one gap after the previous one; a node is moved across its line as `alignment` says (`LmLayout>>offsetOf:in:aligned:`).

Costs: two passes over the nodes, linear.

## Invariants and Assumptions

- Nodes never overlap; every line but a line holding a single node fits in `maximumLength`, unless `nodesPerLine` is positive.
- `direction` is `#rows` or `#columns`; any other value is taken as `#columns`.
"
Class {
	#name : 'LmFlowLayout',
	#superclass : 'LmLayout',
	#instVars : [
		'alignment',
		'horizontalGap',
		'verticalGap',
		'direction',
		'nodesPerLine',
		'maximumLength'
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
LmFlowLayout class >> instanceCells [
	"Rows of four nodes each, whatever their widths, nodes centered in their row (Roassal's cell layout)."

	<sampleInstance>
	^ self new
		  nodesPerLine: 4;
		  alignment: #center;
		  yourself
]

{ #category : 'instances' }
LmFlowLayout class >> instanceColumnCells [
	"Columns of five nodes each, nodes left aligned in their column (Roassal's vertical cell layout)."

	<sampleInstance>
	^ self new
		  direction: #columns;
		  nodesPerLine: 5;
		  yourself
]

{ #category : 'instances' }
LmFlowLayout class >> instanceColumns [
	"A flow filling columns of at most 300 high, from top to bottom, then rightward (Roassal's horizontal flow)."

	<sampleInstance>
	^ self new
		  direction: #columns;
		  maximumLength: 300;
		  yourself
]

{ #category : 'instances' }
LmFlowLayout class >> instanceNarrow [
	"A flow wrapping rows at 200."

	<sampleInstance>
	^ self new
		  maximumLength: 200;
		  yourself
]

{ #category : 'instances' }
LmFlowLayout class >> instanceSpacedRows [
	"Rows of at most 300 wide, nodes close together in a row, rows far apart."

	<sampleInstance>
	^ self new
		  maximumLength: 300;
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
	(aBuilder choice: #direction)
		label: 'Direction';
		choices: #( #rows #columns );
		default: #rows;
		help: 'Rows are filled from left to right and stacked downward; columns are filled from top to bottom and stacked rightward.'.
	(aBuilder number: #horizontalGap)
		label: 'Horizontal gap';
		default: 10;
		minimum: 0;
		help: 'Space between two nodes of a row, or between two columns.'.
	(aBuilder number: #verticalGap)
		label: 'Vertical gap';
		default: 10;
		minimum: 0;
		help: 'Space between two rows, or between two nodes of a column.'.
	(aBuilder number: #maximumLength)
		label: 'Maximum length';
		default: 400;
		minimum: 0;
		help:
			'A line (a row''s width, a column''s height) is wrapped before it gets longer than this; a node longer than this gets a line of its own. Unused when nodes per line is positive.'.
	(aBuilder number: #nodesPerLine)
		label: 'Nodes per line';
		default: 0;
		minimum: 0;
		help: 'When positive, a line is wrapped after this many nodes, whatever its length (cells); 0 wraps at the maximum length.'.
	(aBuilder choice: #alignment)
		label: 'Alignment';
		choices: #( #start #center #end );
		default: #start;
		help: 'Where a node thinner than its line goes: top, center or bottom of a row; left, center or right of a column.'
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
LmFlowLayout >> direction [

	^ direction
]

{ #category : 'accessing' }
LmFlowLayout >> direction: aSymbol [

	direction := aSymbol
]

{ #category : 'accessing' }
LmFlowLayout >> gap: aNumber [
	"Use aNumber as the space between two nodes of a row and between two rows."

	horizontalGap := aNumber.
	verticalGap := aNumber
]

{ #category : 'private' }
LmFlowLayout >> gapBetweenLines [

	^ self isRows
		  ifTrue: [ verticalGap ]
		  ifFalse: [ horizontalGap ]
]

{ #category : 'private' }
LmFlowLayout >> gapInLine [
	"Answer the space between two nodes of a line."

	^ self isRows
		  ifTrue: [ horizontalGap ]
		  ifFalse: [ verticalGap ]
]

{ #category : 'accessing' }
LmFlowLayout >> horizontalGap [

	^ horizontalGap
]

{ #category : 'accessing' }
LmFlowLayout >> horizontalGap: aNumber [

	horizontalGap := aNumber
]

{ #category : 'initialization' }
LmFlowLayout >> initialize [

	super initialize.
	direction := #rows.
	horizontalGap := 10.
	verticalGap := 10.
	maximumLength := 400.
	nodesPerLine := 0.
	alignment := #start
]

{ #category : 'private' }
LmFlowLayout >> isRows [

	^ direction = #rows
]

{ #category : 'private' }
LmFlowLayout >> lengthOf: anExtent [
	"Answer the size of anExtent along a line."

	^ self isRows
		  ifTrue: [ anExtent x ]
		  ifFalse: [ anExtent y ]
]

{ #category : 'private' }
LmFlowLayout >> linesOf: aLevel [
	"Answer the nodes of aLevel cut into lines, each holding at least one node: a line ends after nodesPerLine nodes when it is positive, otherwise before a node that would make it longer than maximumLength."

	| lines line length |
	lines := OrderedCollection new.
	line := OrderedCollection new.
	length := 0.
	aLevel nodes do: [ :each |
		| size |
		size := self lengthOf: (aLevel extentOf: each).
		(line isNotEmpty and: [ self wraps: line before: length + size ]) ifTrue: [
			lines add: line.
			line := OrderedCollection new.
			length := 0 ].
		line add: each.
		length := length + size + self gapInLine ].
	line ifNotEmpty: [ lines add: line ].
	^ lines
]

{ #category : 'accessing' }
LmFlowLayout >> maximumLength [

	^ maximumLength
]

{ #category : 'accessing' }
LmFlowLayout >> maximumLength: aNumber [

	maximumLength := aNumber
]

{ #category : 'deprecated' }
LmFlowLayout >> maximumWidth [

	self
		deprecated: 'Use #maximumLength instead.'
		on: '2026-11-28'
		in: #Pharo15
		transformWith: '`@receiver maximumWidth' -> '`@receiver maximumLength'.
	^ self maximumLength
]

{ #category : 'deprecated' }
LmFlowLayout >> maximumWidth: aNumber [

	self
		deprecated: 'Use #maximumLength: instead.'
		on: '2026-11-28'
		in: #Pharo15
		transformWith: '`@receiver maximumWidth: `@argument' -> '`@receiver maximumLength: `@argument'.
	^ self maximumLength: aNumber
]

{ #category : 'accessing' }
LmFlowLayout >> nodesPerLine [

	^ nodesPerLine
]

{ #category : 'accessing' }
LmFlowLayout >> nodesPerLine: anInteger [

	nodesPerLine := anInteger
]

{ #category : 'placing' }
LmFlowLayout >> place: aLevel [
	"Fill lines (rows or columns, as direction says) one after the other, wrapping them as nodesPerLine or maximumLength says; nodes are aligned across their line as alignment says."

	| placement across |
	placement := LmPlacement on: aLevel.
	across := 0.
	(self linesOf: aLevel) do: [ :line |
		| along thickness |
		along := 0.
		thickness := line inject: 0 into: [ :max :each | max max: (self thicknessOf: (aLevel extentOf: each)) ].
		line do: [ :each |
			| extent |
			extent := aLevel extentOf: each.
			placement
				at: each
				put: (self pointAlong: along across: across + (self offsetOf: (self thicknessOf: extent) in: thickness aligned: alignment)).
			along := along + (self lengthOf: extent) + self gapInLine ].
		across := across + thickness + self gapBetweenLines ].
	^ placement
]

{ #category : 'private' }
LmFlowLayout >> pointAlong: aLength across: aThickness [
	"Answer the point at aLength along the lines and aThickness across them."

	^ self isRows
		  ifTrue: [ aLength @ aThickness ]
		  ifFalse: [ aThickness @ aLength ]
]

{ #category : 'private' }
LmFlowLayout >> thicknessOf: anExtent [
	"Answer the size of anExtent across a line."

	^ self isRows
		  ifTrue: [ anExtent y ]
		  ifFalse: [ anExtent x ]
]

{ #category : 'accessing' }
LmFlowLayout >> verticalGap [

	^ verticalGap
]

{ #category : 'accessing' }
LmFlowLayout >> verticalGap: aNumber [

	verticalGap := aNumber
]

{ #category : 'private' }
LmFlowLayout >> wraps: aLine before: aLength [
	"Answer whether aLine is full, so that the next node, which would end at aLength, starts a new line."

	^ nodesPerLine > 0
		  ifTrue: [ aLine size >= nodesPerLine ]
		  ifFalse: [ aLength > maximumLength ]
]
