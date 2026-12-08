"
I put the placements of the connected components of a level side by side, left to right, top aligned, with a gap between them; with a positive `maximumWidth`, rows are wrapped before they get wider, as `LmSugiyamaLayout` does with its `maximumLayerWidth`.

```
   +-------+  gap  +----+  gap  +--+      left to right, top aligned;
   | comp1 |       |cmp2|       |c3|      with maximumWidth, a row is
   |       |       +----+       +--+      wrapped before it gets wider:
   +-------+                              +--+ +--+
                                          |c4| |c5|   (next row)
```

## Examples

```
LmComponentPacker exampleTwoTrees
```

## Design Rationale

- Graph layouts (force, layered) look wrong when unrelated parts pull or push each other: laying out each component alone and packing the results is simpler and more readable.
- Components keep the order of their first node, so the result is deterministic.

## Usage

`LmForceLayout>>place:` and `LmSugiyamaLayout>>place:` create me and send `place:componentsWith:` with a block placing one component. I hold only my gap and can be reused.
"
Class {
	#name : 'LmComponentPacker',
	#superclass : 'Object',
	#instVars : [
		'gap',
		'maximumWidth'
	],
	#category : 'Laymina-Engine',
	#package : 'Laymina',
	#tag : 'Engine'
}

{ #category : 'examples' }
LmComponentPacker class >> exampleTwoTrees [
	"Inspect two separate trees laid out apart, then put side by side 50 apart."

	<example>
	| graph level |
	graph := LmGraph new.
	graph nodes: #( #a #a1 #a2 #b #b1 ) extent: [ :each | 20 @ 10 ].
	#( #( #a #a1 ) #( #a #a2 ) #( #b #b1 ) ) do: [ :each | graph addEdgeFromModel: each first toModel: each last ].
	level := LmLevel childrenOf: graph.
	^ (self instanceWideGap place: level componentsWith: [ :each | LmTreeLayout new place: each ]) inspect
]

{ #category : 'instances' }
LmComponentPacker class >> instanceWideGap [
	"A packer leaving 50 between components."

	<sampleInstance>
	^ self new
		  gap: 50;
		  yourself
]

{ #category : 'accessing' }
LmComponentPacker >> gap [

	^ gap
]

{ #category : 'accessing' }
LmComponentPacker >> gap: aNumber [

	gap := aNumber
]

{ #category : 'initialization' }
LmComponentPacker >> initialize [

	super initialize.
	gap := 20.
	maximumWidth := 0
]

{ #category : 'packing' }
LmComponentPacker >> keep: aCollectionOfPlacements of: aCollectionOfLevels in: aLevel [
	"Answer one placement for aLevel where the placement of each component holding kept nodes is moved so that the mean center of these nodes is their mean previous center; the components of new nodes only are packed to the right of the others, top aligned."

	| result fresh |
	result := LmPlacement on: aLevel.
	fresh := OrderedCollection new.
	aCollectionOfLevels with: aCollectionOfPlacements do: [ :component :placement |
		| kept |
		kept := component nodes select: [ :each | (aLevel previousCenterOf: each) isNotNil ].
		kept ifEmpty: [ fresh add: placement ] ifNotEmpty: [
			placement translateBy:
				(kept inject: 0 @ 0 into: [ :sum :each | sum + (aLevel previousCenterOf: each) - (placement centerOf: each) ]) / kept size.
			result addAll: placement ] ].
	fresh ifNotEmpty: [
		| packed bounds |
		bounds := result bounds.
		packed := self pack: fresh in: aLevel.
		packed translateBy: bounds right + gap @ bounds top - packed bounds origin.
		result addAll: packed ].
	^ result
]

{ #category : 'accessing' }
LmComponentPacker >> maximumWidth [
	"Answer the width a row of components may not exceed, unless it holds a single component, or 0 to put all of them in one row."

	^ maximumWidth
]

{ #category : 'accessing' }
LmComponentPacker >> maximumWidth: aNumber [

	maximumWidth := aNumber
]

{ #category : 'packing' }
LmComponentPacker >> pack: aCollectionOfPlacements in: aLevel [
	"Answer one placement for aLevel holding the placements of its components side by side, left to right, top aligned, in the order given; a row is wrapped before it gets wider than maximumWidth when it is positive."

	| result x y rowHeight |
	result := LmPlacement on: aLevel.
	x := 0.
	y := 0.
	rowHeight := 0.
	aCollectionOfPlacements do: [ :each |
		| bounds |
		bounds := each bounds.
		(x > 0 and: [ maximumWidth > 0 and: [ x + bounds width > maximumWidth ] ]) ifTrue: [
			x := 0.
			y := y + rowHeight + gap.
			rowHeight := 0 ].
		each translateBy: (x @ y) - bounds origin.
		result addAll: each.
		x := x + bounds width + gap.
		rowHeight := rowHeight max: bounds height ].
	^ result
]

{ #category : 'packing' }
LmComponentPacker >> place: aLevel componentsWith: aBlock [
	"Place each connected component of aLevel with aBlock (component level -> placement) and pack the results; when aLevel has previous centers, components holding kept nodes stay where they were instead."

	| components placements |
	components := aLevel components.
	placements := components collect: aBlock.
	^ aLevel hasPrevious
		  ifTrue: [ self keep: placements of: components in: aLevel ]
		  ifFalse: [ self pack: placements in: aLevel ]
]
