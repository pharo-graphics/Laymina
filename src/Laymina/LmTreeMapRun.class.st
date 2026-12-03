"
I am one computation of `LmTreeMapLayout` on a container: I share its content among its children by weight, then the box of each child among its own children, down to the leaves, and answer the bounds of every node relative to its parent.

```
   container        children by weight      then each child box
   +----------+     +------+---+            +------+---+
   |          |  -> |  A   | B |    ->      | a1|a2| B |
   |          |     |  6   | 3 |            +------+---+
   +----------+     +------+---+            down to the leaves
```

## Examples

```
LmTreeMapLayout exampleNestedPackages
```

## Design Rationale

- **Squarified** (Bruls, Huizing and van Wijk, 2000): boxes are put in strips along the shorter side of the free part, and a strip takes one more node only while that makes its boxes less elongated (`worstRatioOf:side:scale:`). Boxes stay close to squares, which makes areas easy to compare; the order of the children is not kept (heaviest first).
- **Weights are computed once** (`weightOf:`, cached): a node with children weighs the sum of its children, which the whole subtree asks for.

## Usage

1. `LmTreeMapLayout>>boundsOfDescendantsOf:` creates me with `on:layout:` and asks my `bounds`.
2. I am used once and dropped.

## Implementation Notes

1. **Content** (`bounds`): the content of the container starts at its padding and has the extent of the layout.
2. **Sharing** (`squarify:in:`): the nodes of weight above 0 are scaled so that their areas add up to the area of the rectangle, sorted by decreasing weight, then put in strips (`lay:inStripsOf:into:`, `should:take:along:scale:`, `lay:in:scale:into:`), each answering the free part left. A strip of a rectangle wider than high is a column on its left, otherwise a row on its top.
3. **Nesting** (`fill:in:origin:`): each box with children is shrunk by the padding of its node (`contentOf:in:`, down to its center when too small) and shared in turn. Boxes are computed in the coordinates of the container and stored relative to the parent of each node.

Costs: sorting the children of each node, and for each strip a check that sums its boxes again each time it grows, quadratic in the length of a strip; small for hundreds of children.

## Invariants and Assumptions

- The boxes of the children of a node lie inside its content and do not overlap.
"
Class {
	#name : 'LmTreeMapRun',
	#superclass : 'Object',
	#instVars : [
		'layout',
		'container',
		'weights',
		'bounds'
	],
	#category : 'Laymina-Layouts-Packing',
	#package : 'Laymina',
	#tag : 'Layouts-Packing'
}

{ #category : 'instance creation' }
LmTreeMapRun class >> on: aContainer layout: aTreeMapLayout [

	^ self new setContainer: aContainer layout: aTreeMapLayout
]

{ #category : 'running' }
LmTreeMapRun >> bounds [
	"Fill the content of my container, inside its padding, then each node with children inside its own padding; answer the bounds of every node, relative to its parent."

	self fill: container in: (container padding asPoint extent: layout extent) origin: 0 @ 0.
	^ bounds
]

{ #category : 'private' }
LmTreeMapRun >> contentOf: aNode in: aBox [
	"Answer the part of aBox the children of aNode fill: aBox inside the padding of aNode, or its center when aBox is too small for the padding."

	^ aBox insetBy: (aNode padding min: (aBox width min: aBox height) / 2)
]

{ #category : 'private' }
LmTreeMapRun >> fill: aContainer in: aRectangle origin: aPoint [
	"Share aRectangle among the children of aContainer, whose top-left corner is at aPoint; both are in the coordinates of my container."

	| boxes |
	boxes := self squarify: aContainer children in: aRectangle.
	aContainer children do: [ :each |
		| box |
		box := boxes at: each.
		bounds at: each put: (box translateBy: aPoint negated).
		each isLeaf ifFalse: [ self fill: each in: (self contentOf: each in: box) origin: box origin ] ]
]

{ #category : 'private' }
LmTreeMapRun >> lay: aRow in: aRectangle scale: aScale into: aDictionary [
	"Put the boxes of aRow in a strip along the shorter side of aRectangle, as thick as their areas need, and answer the rest of aRectangle."

	| rowArea |
	rowArea := aRow inject: 0 into: [ :sum :each | sum + ((self weightOf: each) * aScale) ].
	aRectangle area <= 0 ifTrue: [ ^ aRectangle ].
	aRectangle width >= aRectangle height
		ifTrue: [
			| width y |
			width := rowArea / aRectangle height.
			y := aRectangle top.
			aRow do: [ :each |
				| height |
				height := (self weightOf: each) * aScale / width.
				aDictionary at: each put: (aRectangle left @ y extent: width @ height).
				y := y + height ].
			^ aRectangle left + width @ aRectangle top corner: aRectangle corner ]
		ifFalse: [
			| height x |
			height := rowArea / aRectangle width.
			x := aRectangle left.
			aRow do: [ :each |
				| width |
				width := (self weightOf: each) * aScale / height.
				aDictionary at: each put: (x @ aRectangle top extent: width @ height).
				x := x + width ].
			^ aRectangle left @ (aRectangle top + height) corner: aRectangle corner ]
]

{ #category : 'private' }
LmTreeMapRun >> lay: aCollectionOfNodes inStripsOf: aRectangle into: aDictionary [
	"Share aRectangle among nodes of weight above 0: the heaviest first, put in strips along the shorter side of the free part, a strip taking one more node as long as that makes its boxes less elongated (Bruls, Huizing and van Wijk)."

	| scale queue free strip |
	scale := aRectangle area / (aCollectionOfNodes inject: 0 into: [ :sum :each | sum + (self weightOf: each) ]).
	queue := (aCollectionOfNodes asArray sort: [ :a :b | (self weightOf: a) >= (self weightOf: b) ]) asOrderedCollection.
	free := aRectangle.
	strip := OrderedCollection new.
	[ queue isEmpty ] whileFalse: [
		(self
			 should: strip
			 take: queue first
			 along: (free width min: free height)
			 scale: scale)
			ifTrue: [ strip add: queue removeFirst ]
			ifFalse: [
				free := self
					        lay: strip
					        in: free
					        scale: scale
					        into: aDictionary.
				strip := OrderedCollection new ] ].
	self
		lay: strip
		in: free
		scale: scale
		into: aDictionary
]

{ #category : 'initialization' }
LmTreeMapRun >> setContainer: aContainer layout: aTreeMapLayout [

	container := aContainer.
	layout := aTreeMapLayout.
	weights := IdentityDictionary new.
	bounds := IdentityDictionary new
]

{ #category : 'private' }
LmTreeMapRun >> should: aStrip take: aNode along: aNumber scale: aScale [
	"Answer whether aNode joins aStrip laid along a side of length aNumber: when aStrip is empty, or when its boxes get no more elongated with aNode."

	^ aStrip isEmpty or: [
		  (self worstRatioOf: (aStrip copyWith: aNode) side: aNumber scale: aScale)
		  <= (self worstRatioOf: aStrip side: aNumber scale: aScale) ]
]

{ #category : 'private' }
LmTreeMapRun >> squarify: aCollectionOfNodes in: aRectangle [
	"Answer a box for each node, sharing aRectangle by weight; a node of weight 0 gets an empty box."

	| boxes heavy |
	boxes := IdentityDictionary new.
	aCollectionOfNodes do: [ :each | boxes at: each put: (aRectangle origin extent: 0 @ 0) ].
	heavy := aCollectionOfNodes select: [ :each | (self weightOf: each) > 0 ].
	(heavy isEmpty or: [ aRectangle area <= 0 ]) ifFalse: [ self lay: heavy inStripsOf: aRectangle into: boxes ].
	^ boxes
]

{ #category : 'private' }
LmTreeMapRun >> weightOf: aNode [

	^ weights at: aNode ifAbsentPut: [
		  aNode isLeaf
			  ifTrue: [ layout weightOfLeaf: aNode ]
			  ifFalse: [ aNode children inject: 0 into: [ :sum :each | sum + (self weightOf: each) ] ] ]
]

{ #category : 'private' }
LmTreeMapRun >> worstRatioOf: aRow side: aNumber scale: aScale [
	"Answer the largest aspect ratio (long side over short side) of the boxes of aRow laid along a side of length aNumber."

	| areas sum |
	aNumber <= 0 ifTrue: [ ^ Float infinity ].
	areas := aRow collect: [ :each | (self weightOf: each) * aScale ].
	sum := areas sum.
	^ aNumber squared * areas max / sum squared max: sum squared / (aNumber squared * areas min)
]
