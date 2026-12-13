"
I size and pack, top-down, the whole tree below a container laid out by an `LmCirclePackLayout` that has an extent: every leaf gets a circle whose area follows its weight, every container the smallest circle around its children plus its padding, and the whole drawing is scaled so that the circle of the container fills the extent of the layout. `bounds` answers the bounds of every node, relative to its parent.

## Examples

```
LmCirclePackLayout exampleFittedPackages
```

## Design Rationale

- I pack the tree in the units of the weights, then scale it once: the sizes of the leaves cannot be known before the size of the whole drawing is, unlike the bottom-up layout where each container is laid out from the extents of its children.
- Gaps and paddings are given in pixels but packed in the units of the weights, so they depend on the scale, which depends on them: I pack again with the scale found until it settles (`maximumPackings`). d3 stops after a second packing; its gaps then come out a little smaller than asked.
- Children are packed grown by half a gap; growing every circle alike grows their smallest enclosing circle by as much, so I shrink it back and the outer children touch their container.

## Usage

1. `LmLayoutEngine>>layOut:` sees that the layout of a container sizes its nodes (`LmCirclePackLayout>>sizesNodes`, true with an extent) and sends `LmLayoutEngine>>layOutTopDown:with:`.
2. That asks the layout for `boundsOfDescendantsOf:from:into:`, which creates me (`on:layout:`) and answers my `bounds`; the engine stores them in its result and marks every node as a circle.

An instance serves one layout run and is then dropped.

## Implementation Notes

- The layouts of the nested containers are ignored: as with `LmTreeMapLayout`, the top-down layout takes the whole subtree.
- `LmCirclePackRun` packs the children of each container; I keep the radius of each node and the offset of each child from the center of its parent.
"
Class {
	#name : 'LmCirclePackTreeRun',
	#superclass : 'Object',
	#instVars : [
		'layout',
		'container',
		'radii',
		'offsets'
	],
	#category : 'Laymina-Layouts-Packing',
	#package : 'Laymina',
	#tag : 'Layouts-Packing'
}

{ #category : 'instance creation' }
LmCirclePackTreeRun class >> on: aContainer layout: aLayout [
	"Answer a run packing the whole tree below aContainer for aLayout, an LmCirclePackLayout with an extent."

	^ self new setContainer: aContainer layout: aLayout
]

{ #category : 'running' }
LmCirclePackTreeRun >> bounds [
	"Answer the bounds of every node below my container, each relative to its parent, so that the circle of my container fills the extent of my layout. The tree is packed first without gaps nor padding, in the units of the weights, to learn the scale; then again with the gaps and paddings divided by that scale, until the scale settles, so that they keep their size in pixels once scaled (d3 stops after the second packing)."

	| scale target answer |
	answer := IdentityDictionary new.
	container children ifEmpty: [ ^ answer ].
	target := layout laidOutExtent x / 2.
	self pack: container unit: 0.
	(radii at: container) isZero ifTrue: [ ^ answer ].
	scale := target / (radii at: container).
	self maximumPackings timesRepeat: [
		| previous |
		previous := scale.
		self pack: container unit: 1 / scale.
		scale := target / (radii at: container).
		(scale - previous) abs < (previous / 10000) ifTrue: [
			self
				placeChildrenOf: container
				around: (container padding + target) asPoint
				scale: scale
				into: answer.
			^ answer ] ].
	self
		placeChildrenOf: container
		around: (container padding + target) asPoint
		scale: scale
		into: answer.
	^ answer
]

{ #category : 'private' }
LmCirclePackTreeRun >> maximumPackings [
	"Answer how many times at most the tree is packed again while its scale settles."

	^ 10
]

{ #category : 'private' }
LmCirclePackTreeRun >> orderedChildrenOf: aNode [
	"Answer the children of aNode in the order they are packed: as given, or the largest first (LmCirclePackLayout>>order:)."

	layout order = #largestFirst ifFalse: [ ^ aNode children asArray ].
	^ aNode children asArray sorted: [ :a :b | (radii at: a) >= (radii at: b) ]
]

{ #category : 'private' }
LmCirclePackTreeRun >> pack: aNode unit: aNumber [
	"Pack the children of aNode, after their own children, and keep the radius of aNode and where each child lies from its center, in the units of the weights; aNumber is the size of one pixel in those units, for the gaps and the paddings. The children are packed grown by half a gap, which keeps the gap between them; their enclosing circle, grown alike, shrinks back by as much."

	| children run padding halfGap |
	aNode isLeaf ifTrue: [ ^ radii at: aNode put: (layout leafRadiusOf: aNode) ].
	aNode children do: [ :each | self pack: each unit: aNumber ].
	children := self orderedChildrenOf: aNode.
	halfGap := layout gap * aNumber / 2.
	run := LmCirclePackRun radii: (children collect: [ :each | (radii at: each) + halfGap ]).
	children doWithIndex: [ :each :index | offsets at: each put: (run centers at: index) - run enclosingCenter ].
	padding := aNode == container
		           ifTrue: [ 0 ]
		           ifFalse: [ aNode padding ].
	radii at: aNode put: (children ifEmpty: [ 0 ] ifNotEmpty: [ run enclosingRadius - halfGap ]) + (padding * aNumber)
]

{ #category : 'private' }
LmCirclePackTreeRun >> placeChildrenOf: aNode around: aPoint scale: aNumber into: aDictionary [
	"Put in aDictionary the bounds of the children of aNode, whose center is at aPoint in the coordinates of aNode, scaled by aNumber, then those of their children."

	aNode children do: [ :each |
		| radius |
		radius := (radii at: each) * aNumber.
		aDictionary at: each put: (aPoint + ((offsets at: each) * aNumber) - radius extent: (2 * radius) asPoint).
		each isLeaf ifFalse: [
			self
				placeChildrenOf: each
				around: radius asPoint
				scale: aNumber
				into: aDictionary ] ]
]

{ #category : 'initialization' }
LmCirclePackTreeRun >> setContainer: aContainer layout: aLayout [

	container := aContainer.
	layout := aLayout.
	radii := IdentityDictionary new.
	offsets := IdentityDictionary new
]
