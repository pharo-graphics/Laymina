"
I put the placements of the connected components of a level side by side, left to right, top aligned, with a gap between them.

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
		'gap'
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
	gap := 20
]

{ #category : 'packing' }
LmComponentPacker >> pack: aCollectionOfPlacements in: aLevel [
	"Answer one placement for aLevel holding the placements of its components side by side, left to right, top aligned, in the order given."

	| result x |
	result := LmPlacement on: aLevel.
	x := 0.
	aCollectionOfPlacements do: [ :each |
		| bounds |
		bounds := each bounds.
		each translateBy: x @ 0 - bounds origin.
		result addAll: each.
		x := x + bounds width + gap ].
	^ result
]

{ #category : 'packing' }
LmComponentPacker >> place: aLevel componentsWith: aBlock [
	"Place each connected component of aLevel with aBlock (component level -> placement) and pack the results."

	^ self pack: (aLevel components collect: aBlock) in: aLevel
]
