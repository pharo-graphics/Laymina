"
I put the nodes of a level one after the other along an axis, in level order, `gap` apart, and align them across the axis on their start, center or end. My subclasses choose the axis: `LmHorizontalLineLayout` makes a row, `LmVerticalLineLayout` a column. See `LmLayout` for what all layouts share.

```
   axis -->                          alignment across the axis:
   [a]   [bbb]   [c]                 #start   #center   #end
   gap apart, in level order         [a][B]   [a]       [a]
                                        [B]   [B]   [B]
                                     (a row: top, middle, bottom)
```

## Examples

```
LmHorizontalLineLayout exampleCollectionHierarchy.
LmVerticalLineLayout exampleCollectionHierarchy
```

## Design Rationale

- **One algorithm for both directions,** written in terms of a main axis and a cross axis; subclasses only map them to x and y (`mainOf:`, `crossOf:`, `pointAlong:across:`).
- Edges are ignored by the placement and drawn by the router.

## Usage

1. Users create a subclass instance (`LmHorizontalLineLayout new gap: 5`), set parameters and give it to a container with `LmNodeContainer>>layout:`.
2. My parameters, described by `parameters`:
	- `gap` (10): space between two neighbors along the axis.
	- `alignment` (`#center`): `#start`, `#center` or `#end`, where nodes sit across the axis.
3. I keep no state between two calls of `place:`.

## Implementation Notes

1. **Thickness** (`place:`): a first pass takes the largest size of the nodes across the axis.
2. **Placement**: a second pass puts each node at the current position along the axis and at its alignment offset across it (0 for `#start`, half of the free room for `#center`, all of it for `#end`), then advances by its size along the axis plus `gap`.

Costs: two passes over the nodes, linear.

## Invariants and Assumptions

- Nodes never overlap, two neighbors are exactly `gap` apart, and every node lies within the thickness of the line.
"
Class {
	#name : 'LmLineLayout',
	#superclass : 'LmLayout',
	#instVars : [
		'gap',
		'alignment'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'instances' }
LmLineLayout class >> instanceAlignedOnStart [
	"A line aligning nodes on their top (horizontal) or left (vertical) side; an abstract class answers its first concrete subclass."

	<sampleInstance>
	^ self instanceDefault
		  alignment: #start;
		  yourself
]

{ #category : 'testing' }
LmLineLayout class >> isAbstract [

	^ self == LmLineLayout
]

{ #category : 'describing' }
LmLineLayout class >> parametersOn: aBuilder [

	super parametersOn: aBuilder.
	(aBuilder number: #gap)
		label: 'Gap';
		default: 10;
		minimum: 0;
		help: 'Space between two consecutive nodes.'.
	(aBuilder choice: #alignment)
		label: 'Alignment';
		choices: #( #start #center #end );
		default: #center;
		help: 'How nodes of different sizes line up across the line.'
]

{ #category : 'describing' }
LmLineLayout class >> usesEdges [

	^ false
]

{ #category : 'accessing' }
LmLineLayout >> alignment [

	^ alignment
]

{ #category : 'accessing' }
LmLineLayout >> alignment: aSymbol [

	alignment := aSymbol
]

{ #category : 'private' }
LmLineLayout >> crossOf: anExtent [
	"Answer the size of anExtent across my axis."

	^ self subclassResponsibility
]

{ #category : 'accessing' }
LmLineLayout >> gap [

	^ gap
]

{ #category : 'accessing' }
LmLineLayout >> gap: aNumber [

	gap := aNumber
]

{ #category : 'initialization' }
LmLineLayout >> initialize [

	super initialize.
	gap := 10.
	alignment := #center
]

{ #category : 'private' }
LmLineLayout >> mainOf: anExtent [
	"Answer the size of anExtent along my axis."

	^ self subclassResponsibility
]

{ #category : 'private' }
LmLineLayout >> offsetOf: aSize in: aThickness [

	^ self offsetOf: aSize in: aThickness aligned: alignment
]

{ #category : 'placing' }
LmLineLayout >> place: aLevel [
	"Put the nodes one after the other along my axis, in level order."

	| placement thickness position |
	placement := LmPlacement on: aLevel.
	thickness := aLevel nodes inject: 0 into: [ :max :each | max max: (self crossOf: (aLevel extentOf: each)) ].
	position := 0.
	aLevel nodes do: [ :each |
		| extent |
		extent := aLevel extentOf: each.
		placement at: each put: (self pointAlong: position across: (self offsetOf: (self crossOf: extent) in: thickness)).
		position := position + (self mainOf: extent) + gap ].
	^ placement
]

{ #category : 'private' }
LmLineLayout >> pointAlong: aMainCoordinate across: aCrossCoordinate [

	^ self subclassResponsibility
]
