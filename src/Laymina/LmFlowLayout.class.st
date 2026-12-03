"
I put the nodes of a level in lines, in level order: rows filled from left to right and stacked downward, or columns filled from top to bottom and stacked rightward (`direction`). A line is wrapped after `nodesPerLine` nodes when it is positive (cells), otherwise before the next node would make it longer than the line length: `maximumLength`, or, when `aspectRatio` is positive, the length that brings the whole block closest to that width divided by height. Nodes are aligned across their line, or stretched to its thickness (`alignment`). Every second line may run backward (`lineOrder`), as a snake. See `LmLayout` for what all layouts share.

```
   direction #rows               lineOrder #alternate (snake)
   [1] [2] [3] [4]               [1] [2] [3] [4]
   [5] [6] [7] [8]   wrap at     [8] [7] [6] [5]
   [9] [10]          maximum-    [9] [10]
                     Length, nodesPerLine or aspectRatio
```

## Examples

```
LmFlowLayout exampleCollectionHierarchy.
LmBlocGraphBuilder exampleCells.
LmBlocGraphBuilder exampleColumns.
LmBlocGraphBuilder exampleSnake
```

## Design Rationale

- **Lines are independent.** Unlike `LmGridLayout`, lines do not share cell sizes: nodes are packed the way words are in a paragraph, and a line is as thick as its thickest node.
- **One layout for Roassal's four.** Roassal has a flow (rows wrapped at a width), a horizontal flow (columns wrapped at a height), a cell layout (rows of a fixed count) and a vertical cell layout (columns of a fixed count). They differ only by the axis and by the wrapping rule, so I take both as parameters: `direction` and `nodesPerLine`. The placement is written once along and across a line (`lengthOf:`, `thicknessOf:`, `pointAlong:across:`).
- **Gaps keep their screen meaning.** `horizontalGap` is always horizontal: between two nodes of a row, or between two columns; `verticalGap` likewise. Turning rows into columns therefore does not swap the gaps a user set.
- **An aspect ratio searches the line length; it does not simulate.** Telescope estimates the block with a separate simulator that its own code flags as approximate. I bisect the line length and run my own wrapping pass on each try, so the lines I keep are exactly the lines I place. Unlike `LmRectanglePackLayout>>aspectRatio`, which packs the nodes largest first, the nodes keep their order.
- **Stretching is an alignment.** Telescope marks single nodes with `occupyMaxSpace`; I offer it as a fourth `alignment`, for the whole layout, as UI-like rows of buttons or cells need. It is the only case where I change the extent of a node, which I record in the placement (`LmPlacement>>at:put:extent:`); the engine copies it into the result and `LmBlocGraphBuilder` resizes the element.
- **A snake reverses lines; it does not reorder nodes.** With `lineOrder` `#alternate`, lines are cut exactly as without it, and every second line is mirrored within the length of the longest line, so it ends under the end of the line before it. The next node is then always next to the previous one, and edges between consecutive nodes stay short (AntV G6's snake layout). It is a choice rather than a new class, since only the placement of a line changes.
- **A too long node is not split nor shrunk:** it starts a line of its own, which is then longer than `maximumLength`.
- Edges are ignored by the placement and drawn by the router.

## Usage

1. Users create me (`LmFlowLayout new`), set parameters and give me to a container with `LmNodeContainer>>layout:`; `LmComponentsLayout` uses me by default to arrange its components.
2. My parameters, described by `parameters`:
	- `direction` (`#rows`): `#rows` or `#columns`.
	- `horizontalGap` (10) and `verticalGap` (10): space between nodes and lines, in screen directions. `gap:` sets both.
	- `maximumLength` (400): width of a row or height of a column a line may not exceed, unless it holds a single node. Unused when `nodesPerLine` or `aspectRatio` is positive.
	- `nodesPerLine` (0): when positive, the number of nodes of every line but the last.
	- `aspectRatio` (0): when positive, the width divided by the height the whole block should come closest to (1 for a square); it replaces `maximumLength`. Unused when `nodesPerLine` is positive.
	- `lineOrder` (`#sameDirection`): `#alternate` makes every second line run backward, right to left for rows, bottom to top for columns.
	- `alignment` (`#start`): where a node thinner than its line goes, `#start` (top of a row, left of a column), `#center` or `#end`; `#stretch` makes it as thick as its line instead (as high as its row, as wide as its column), keeping its length.
3. I keep no state between two calls of `place:`. `maximumWidth:` is the deprecated name of `maximumLength:`.

## Implementation Notes

1. **Lines** (`linesOf:`): a pass keeps the length of the current line. A node that is not first in its line starts a new one when `wraps:before:` says so: the line holds `nodesPerLine` nodes already, or the node would end past the line length (`linesOf:within:`). With `aspectRatio`, `linesFittingAspectRatioOf:` bisects that length between the longest node and the whole level in one line: a longer length never makes more lines, so the block's length over thickness grows with it. It keeps the closest block met, measuring how far it is from the ratio with a logarithm so that twice too wide and twice too high count the same. The pass is greedy: lines are filled as much as possible and never balanced afterwards.
2. **Placement** (`place:`): each line is as thick as its thickest node and starts one gap after the previous one; a node is moved across its line as `alignment` says (`LmLayout>>offsetOf:in:aligned:`), or stretched to the thickness of its line (`boundsOf:at:inLineAt:thick:`).

Costs: two passes over the nodes, linear; with `aspectRatio`, one more pass per bisection step, about log2 of the whole level's length in steps.

## Invariants and Assumptions

- Nodes keep their extent, unless `alignment` is `#stretch`: then only their thickness across the line changes.
- Nodes never overlap; every line but a line holding a single node fits in `maximumLength`, unless `nodesPerLine` or `aspectRatio` is positive.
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
		'maximumLength',
		'aspectRatio',
		'lineOrder'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmFlowLayout class >> description [

	^ 'Puts the nodes in rows (or columns), in their order, starting a new line when the current one would get longer than the maximum length, or so that the whole block comes close to an aspect ratio.'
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
LmFlowLayout class >> instanceSnake [
	"Rows of five nodes each, every second row running from right to left, so that the next node is always next to the previous one (AntV G6's snake layout)."

	<sampleInstance>
	^ self new
		  nodesPerLine: 5;
		  gap: 30;
		  lineOrder: #alternate;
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

{ #category : 'instances' }
LmFlowLayout class >> instanceStretched [
	"Rows whose nodes are all as high as their row, like the cells of a toolbar (Telescope's occupyMaxSpace)."

	<sampleInstance>
	^ self new
		  alignment: #stretch;
		  yourself
]

{ #category : 'instances' }
LmFlowLayout class >> instanceWide [
	"Rows wrapped so that the whole block is about twice as wide as high, whatever the sizes of the nodes (Telescope's ratio)."

	<sampleInstance>
	^ self new
		  aspectRatio: 2;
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
	(aBuilder choice: #lineOrder)
		label: 'Line order';
		choices: #( #sameDirection #alternate );
		default: #sameDirection;
		help:
			'Whether every line runs the same way, or every second line runs backward (right to left for rows, bottom to top for columns), so that the next node is always next to the previous one, as in a snake.'.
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
			'A line (a row''s width, a column''s height) is wrapped before it gets longer than this; a node longer than this gets a line of its own. Unused when nodes per line or aspect ratio is positive.'.
	(aBuilder number: #nodesPerLine)
		label: 'Nodes per line';
		default: 0;
		minimum: 0;
		help: 'When positive, a line is wrapped after this many nodes, whatever its length (cells); 0 wraps at the maximum length.'.
	(aBuilder number: #aspectRatio)
		label: 'Aspect ratio';
		default: 0.0;
		minimum: 0;
		maximum: 10;
		help:
			'When positive, lines are wrapped so that the whole block comes closest to this width divided by height (1 for a square, 1.78 for 16:9, 2 for twice as wide as high), whatever the maximum length; 0 wraps at the maximum length. Unused when nodes per line is positive.'.
	(aBuilder choice: #alignment)
		label: 'Alignment';
		choices: #( #start #center #end #stretch );
		default: #start;
		help:
			'Where a node thinner than its line goes: top, center or bottom of a row; left, center or right of a column. Stretch makes it as thick as its line instead: as high as its row, or as wide as its column.'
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
LmFlowLayout >> aspectRatio [
	"Answer the width divided by the height the block of lines should come close to, or 0 when lines are wrapped at the maximum length."

	^ aspectRatio
]

{ #category : 'accessing' }
LmFlowLayout >> aspectRatio: aNumber [

	aspectRatio := aNumber
]

{ #category : 'private' }
LmFlowLayout >> boundsOf: anExtent at: aLength inLineAt: aThickness thick: aLineThickness [
	"Answer the rectangle a node of anExtent takes at aLength along a line that starts at aThickness across the lines and is aLineThickness thick: moved across the line as alignment says, or stretched to its thickness."

	alignment = #stretch ifTrue: [
		^ (self pointAlong: aLength across: aThickness) extent: (self pointAlong: (self lengthOf: anExtent) across: aLineThickness) ].
	^ (self
		   pointAlong: aLength
		   across: aThickness + (self offsetOf: (self thicknessOf: anExtent) in: aLineThickness aligned: alignment)) extent: anExtent
]

{ #category : 'accessing' }
LmFlowLayout >> direction [

	^ direction
]

{ #category : 'accessing' }
LmFlowLayout >> direction: aSymbol [

	direction := aSymbol
]

{ #category : 'private' }
LmFlowLayout >> distanceOf: aRatio from: aTarget [
	"Answer how far aRatio is from aTarget, the same for twice too much and twice too little."

	^ (aRatio / aTarget) ln abs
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
	aspectRatio := 0.0.
	alignment := #start.
	lineOrder := #sameDirection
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
LmFlowLayout >> lengthOfLine: someNodes in: aLevel [
	"Answer the length of a line holding someNodes, gaps included."

	^ (someNodes inject: 0 into: [ :sum :each | sum + (self lengthOf: (aLevel extentOf: each)) ])
	  + ((someNodes size - 1) * self gapInLine)
]

{ #category : 'accessing' }
LmFlowLayout >> lineOrder [
	"Answer how consecutive lines run: #sameDirection, or #alternate for a snake."

	^ lineOrder
]

{ #category : 'accessing' }
LmFlowLayout >> lineOrder: aSymbol [

	lineOrder := aSymbol
]

{ #category : 'private' }
LmFlowLayout >> linesFittingAspectRatioOf: aLevel [
	"Answer the lines of aLevel whose block is the closest to aspectRatio, searching line lengths from the longest node (at most one node per line) to the whole level in one line."

	aLevel nodes ifEmpty: [ ^ OrderedCollection new ].
	^ self
		  linesOf: aLevel
		  closestTo: self ratioAlongLines
		  from: (self longestNodeOf: aLevel)
		  to: (self lengthOfLine: aLevel nodes in: aLevel)
]

{ #category : 'private' }
LmFlowLayout >> linesOf: aLevel [
	"Answer the nodes of aLevel cut into lines, each holding at least one node: a line ends after nodesPerLine nodes when it is positive, otherwise before a node that would make it longer than the line length, which comes from aspectRatio when it is positive and is maximumLength otherwise."

	^ (nodesPerLine <= 0 and: [ aspectRatio > 0 ])
		  ifTrue: [ self linesFittingAspectRatioOf: aLevel ]
		  ifFalse: [ self linesOf: aLevel within: maximumLength ]
]

{ #category : 'private' }
LmFlowLayout >> linesOf: aLevel closestTo: aRatio from: aShortLength to: aLongLength [
	"Answer the lines of aLevel, wrapped at a length between aShortLength and aLongLength, whose block is the closest to aRatio (along the lines over across them). A longer length never makes more lines, so the block's ratio grows with it: the length is bisected, keeping the closest block met. Each try is one linear pass."

	| low high best bestDistance |
	low := aShortLength.
	high := aLongLength.
	best := self linesOf: aLevel within: high.
	bestDistance := self distanceOf: (self ratioOf: best in: aLevel) from: aRatio.
	[ high - low > 0.5 ] whileTrue: [
		| middle lines ratio |
		middle := (low + high) / 2.
		lines := self linesOf: aLevel within: middle.
		ratio := self ratioOf: lines in: aLevel.
		(self distanceOf: ratio from: aRatio) < bestDistance ifTrue: [
			best := lines.
			bestDistance := self distanceOf: ratio from: aRatio ].
		ratio < aRatio
			ifTrue: [ low := middle ]
			ifFalse: [ high := middle ] ]. 
	^ best
]

{ #category : 'private' }
LmFlowLayout >> linesOf: aLevel within: aLength [
	"Answer the nodes of aLevel cut into lines, each holding at least one node: a line ends after nodesPerLine nodes when it is positive, otherwise before a node that would make it longer than aLength."

	| lines line length |
	lines := OrderedCollection new.
	line := OrderedCollection new.
	length := 0.
	aLevel nodes do: [ :each |
		| size |
		size := self lengthOf: (aLevel extentOf: each).
		(line isNotEmpty and: [ self wraps: line before: length + size within: aLength ]) ifTrue: [
			lines add: line.
			line := OrderedCollection new.
			length := 0 ].
		line add: each.
		length := length + size + self gapInLine ].
	line ifNotEmpty: [ lines add: line ].
	^ lines
]

{ #category : 'private' }
LmFlowLayout >> longestNodeOf: aLevel [
	"Answer the length along a line of the longest node of aLevel."

	^ aLevel nodes inject: 0 into: [ :max :each | max max: (self lengthOf: (aLevel extentOf: each)) ]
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
	"Fill lines (rows or columns, as direction says) one after the other, wrapping them as nodesPerLine, aspectRatio or maximumLength says; with lineOrder #alternate, every second line runs backward from the end of the longest line. Nodes are aligned across their line as alignment says, or stretched to its thickness."

	| placement lines blockLength across |
	placement := LmPlacement on: aLevel.
	lines := self linesOf: aLevel.
	blockLength := lines inject: 0 into: [ :max :line | max max: (self lengthOfLine: line in: aLevel) ].
	across := 0.
	lines doWithIndex: [ :line :index |
		| along thickness backward |
		along := 0.
		thickness := self thicknessOfLine: line in: aLevel.
		backward := self runsBackward: index.
		line do: [ :each |
			| extent bounds |
			extent := aLevel extentOf: each.
			bounds := self
				          boundsOf: extent
				          at: (self
					           startOf: extent
					           at: along
					           backward: backward
					           within: blockLength)
				          inLineAt: across
				          thick: thickness.
			placement at: each put: bounds origin extent: bounds extent.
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
LmFlowLayout >> ratioAlongLines [
	"Answer aspectRatio, a width divided by a height, as a length along the lines divided by a thickness across them."

	^ self isRows
		  ifTrue: [ aspectRatio ]
		  ifFalse: [ 1 / aspectRatio ]
]

{ #category : 'private' }
LmFlowLayout >> ratioOf: someLines in: aLevel [
	"Answer the length of the block of someLines along the lines divided by its thickness across them, gaps included."

	| along across |
	along := someLines inject: 0 into: [ :max :line | max max: (self lengthOfLine: line in: aLevel) ].
	across := (someLines inject: 0 into: [ :sum :line | sum + (self thicknessOfLine: line in: aLevel) ])
	          + ((someLines size - 1) * self gapBetweenLines).
	^ (along max: 1) / (across max: 1)
]

{ #category : 'private' }
LmFlowLayout >> runsBackward: anIndex [
	"Answer whether line anIndex runs backward: every second line when lineOrder is #alternate, so that the next node is always next to the previous one (a snake)."

	^ lineOrder = #alternate and: [ anIndex even ]
]

{ #category : 'private' }
LmFlowLayout >> startOf: anExtent at: aLength backward: aBoolean within: aBlockLength [
	"Answer where along its line a node of anExtent starts when the nodes before it in the line take aLength: from the start of the block, or, for a line running backward, from its end, aBlockLength away."

	^ aBoolean
		  ifTrue: [ aBlockLength - aLength - (self lengthOf: anExtent) ]
		  ifFalse: [ aLength ]
]

{ #category : 'private' }
LmFlowLayout >> thicknessOf: anExtent [
	"Answer the size of anExtent across a line."

	^ self isRows
		  ifTrue: [ anExtent y ]
		  ifFalse: [ anExtent x ]
]

{ #category : 'private' }
LmFlowLayout >> thicknessOfLine: someNodes in: aLevel [
	"Answer the thickness of a line holding someNodes: the thickness of its thickest node."

	^ someNodes inject: 0 into: [ :max :each | max max: (self thicknessOf: (aLevel extentOf: each)) ]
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
LmFlowLayout >> wraps: aLine before: aLength within: aMaximum [
	"Answer whether aLine is full, so that the next node, which would end at aLength, starts a new line."

	^ nodesPerLine > 0
		  ifTrue: [ aLine size >= nodesPerLine ]
		  ifFalse: [ aLength > aMaximum ]
]
