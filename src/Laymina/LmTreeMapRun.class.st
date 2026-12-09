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
		'bounds',
		'previous',
		'result',
		'rows'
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

	self
		fill: container
		in: (container padding asPoint extent: layout extent)
		origin: 0 @ 0
		depth: 0.
	^ bounds
]

{ #category : 'private' }
LmTreeMapRun >> contentOf: aNode in: aBox [
	"Answer the part of aBox the children of aNode fill: aBox inside the padding of aNode, or its center when aBox is too small for the padding."

	^ aBox insetBy: (aNode padding min: (aBox width min: aBox height) / 2)
]

{ #category : 'private' }
LmTreeMapRun >> fill: aContainer in: aRectangle origin: aPoint depth: anInteger [
	"Share aRectangle among the children of aContainer, whose top-left corner is at aPoint and which is anInteger deep under my container; both are in the coordinates of my container."

	| boxes |
	boxes := self tileChildrenOf: aContainer in: aRectangle depth: anInteger.
	aContainer children do: [ :each |
		| box |
		box := boxes at: each.
		bounds at: each put: (box translateBy: aPoint negated).
		each isLeaf ifFalse: [
			self
				fill: each
				in: (self contentOf: each in: box)
				origin: box origin
				depth: anInteger + 1 ] ]
]

{ #category : 'private' }
LmTreeMapRun >> lay: aCollectionOfNodes along: isHorizontal in: aRectangle into: aDictionary [
	"Cut aRectangle into one box per node, in order, by weight: side by side when isHorizontal, stacked from top to bottom otherwise."

	| total start |
	total := aCollectionOfNodes inject: 0 into: [ :sum :each | sum + (self weightOf: each) ].
	start := 0.
	aCollectionOfNodes do: [ :each |
		| share |
		share := (self weightOf: each) / total.
		aDictionary at: each put: (isHorizontal
			 ifTrue: [ aRectangle left + (start * aRectangle width) @ aRectangle top extent: share * aRectangle width @ aRectangle height ]
			 ifFalse: [
			 aRectangle left @ (aRectangle top + (start * aRectangle height)) extent: aRectangle width @ (share * aRectangle height) ]).
		start := start + share ]
]

{ #category : 'private' }
LmTreeMapRun >> lay: aRow as: aSymbol in: aRectangle scale: aScale into: aDictionary [
	"Put the boxes of aRow in a strip as thick as their areas need: stacked along the left side of aRectangle when aSymbol is #column, side by side across its top when it is #row. Note the strip in my rows; answer the rest of aRectangle."

	| rowArea |
	aRow ifEmpty: [ ^ aRectangle ].
	rows ifNotNil: [
		rows add: {
			aSymbol.
			aRow asArray } ].
	rowArea := aRow inject: 0 into: [ :sum :each | sum + ((self weightOf: each) * aScale) ].
	aRectangle area <= 0 ifTrue: [
		aRow do: [ :each | aDictionary at: each put: (aRectangle origin extent: 0 @ 0) ].
		^ aRectangle ].
	aSymbol = #column
		ifTrue: [
			| width y |
			width := rowArea / aRectangle height min: aRectangle width.
			y := aRectangle top.
			aRow do: [ :each |
				| height |
				height := (self weightOf: each) * aScale / width.
				aDictionary at: each put: (aRectangle left @ y extent: width @ height).
				y := y + height ].
			^ aRectangle left + width @ aRectangle top corner: aRectangle corner ]
		ifFalse: [
			| height x |
			height := rowArea / aRectangle width min: aRectangle height.
			x := aRectangle left.
			aRow do: [ :each |
				| width |
				width := (self weightOf: each) * aScale / height.
				aDictionary at: each put: (x @ aRectangle top extent: width @ height).
				x := x + width ].
			^ aRectangle left @ (aRectangle top + height) corner: aRectangle corner ]
]

{ #category : 'private' }
LmTreeMapRun >> lay: aRow in: aRectangle scale: aScale into: aDictionary [
	"Put the boxes of aRow in a strip along the shorter side of aRectangle, as thick as their areas need, and answer the rest of aRectangle."

	^ self
		  lay: aRow
		  as: (aRectangle width >= aRectangle height
			   ifTrue: [ #column ]
			   ifFalse: [ #row ])
		  in: aRectangle
		  scale: aScale
		  into: aDictionary
]

{ #category : 'private' }
LmTreeMapRun >> lay: aCollectionOfNodes inPreviousRows: aCollectionOfRows of: aRectangle into: aDictionary [
	"Share aRectangle among nodes of weight above 0 as #resquarify does: each previous row (#row or #column, old nodes) keeps its place, its kind and the order of its nodes, with the nodes of aCollectionOfNodes that stand for them (same model) and their new weights; rows left empty are dropped. The nodes no row holds are new: they are squarified in what is left."

	| scale byModel free placed |
	scale := aRectangle area / (aCollectionOfNodes inject: 0 into: [ :sum :each | sum + (self weightOf: each) ]).
	byModel := Dictionary new.
	aCollectionOfNodes do: [ :each | byModel at: each model put: each ].
	free := aRectangle.
	placed := IdentitySet new.
	aCollectionOfRows do: [ :row |
		| nodes |
		nodes := (row second collect: [ :old | byModel at: old model ifAbsent: [ nil ] ]) reject: [ :each |
			         each isNil or: [ placed includes: each ] ].
		placed addAll: nodes.
		free := self
			        lay: nodes
			        as: row first
			        in: free
			        scale: scale
			        into: aDictionary ].
	(aCollectionOfNodes reject: [ :each | placed includes: each ]) ifNotEmpty: [ :new |
		self lay: new inStripsOf: free into: aDictionary ]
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

{ #category : 'accessing' }
LmTreeMapRun >> previous: aResultOrNil [
	"The result to stay close to (#resquarify), or nil."

	previous := aResultOrNil
]

{ #category : 'private' }
LmTreeMapRun >> previousRowsOf: aContainer [
	"Answer the rows the previous result tiled the node standing for aContainer in (same model, or both graphs), or nil."

	| old |
	previous ifNil: [ ^ nil ].
	old := aContainer isGraph
		       ifTrue: [ previous graph ]
		       ifFalse: [ previous graph nodeFor: aContainer model ifAbsent: [ nil ] ].
	^ old ifNotNil: [ previous tilingOf: old ]
]

{ #category : 'accessing' }
LmTreeMapRun >> result: aResultOrNil [
	"The result being filled, where I keep the rows of each squarified tiling, or nil."

	result := aResultOrNil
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
LmTreeMapRun >> split: aCollectionOfNodes in: aRectangle into: aDictionary [
	"Cut the nodes, in order, where their weights come closest to two halves, cut aRectangle across its longer side by the weights of the two parts, and go on in each part (d3's treemapBinary)."

	| nodeWeights total running cut best share |
	aCollectionOfNodes size = 1 ifTrue: [ ^ aDictionary at: aCollectionOfNodes first put: aRectangle ].
	nodeWeights := aCollectionOfNodes collect: [ :each | self weightOf: each ].
	total := nodeWeights sum.
	running := 0.
	best := Float infinity.
	cut := 1.
	1 to: nodeWeights size - 1 do: [ :index |
		running := running + (nodeWeights at: index).
		(running - (total / 2)) abs < best ifTrue: [
			best := (running - (total / 2)) abs.
			cut := index ] ].
	share := (nodeWeights first: cut) sum / total.
	aRectangle width >= aRectangle height
		ifTrue: [
			self
				split: (aCollectionOfNodes first: cut)
				in: (aRectangle origin extent: share * aRectangle width @ aRectangle height)
				into: aDictionary.
			self
				split: (aCollectionOfNodes allButFirst: cut)
				in: (aRectangle left + (share * aRectangle width) @ aRectangle top corner: aRectangle corner)
				into: aDictionary ]
		ifFalse: [
			self
				split: (aCollectionOfNodes first: cut)
				in: (aRectangle origin extent: aRectangle width @ (share * aRectangle height))
				into: aDictionary.
			self
				split: (aCollectionOfNodes allButFirst: cut)
				in: (aRectangle left @ (aRectangle top + (share * aRectangle height)) corner: aRectangle corner)
				into: aDictionary ]
]

{ #category : 'private' }
LmTreeMapRun >> tileChildrenOf: aContainer in: aRectangle depth: anInteger [
	"Answer a box for each child of aContainer, sharing aRectangle by weight with the tiling of my layout; a node of weight 0 gets an empty box. A squarified tiling notes its rows in my result."

	| boxes heavy tiling |
	boxes := IdentityDictionary new.
	aContainer children do: [ :each | boxes at: each put: (aRectangle origin extent: 0 @ 0) ].
	heavy := aContainer children select: [ :each | (self weightOf: each) > 0 ].
	(heavy isEmpty or: [ aRectangle area <= 0 ]) ifTrue: [ ^ boxes ].
	tiling := layout tiling.
	tiling = #sliceDice ifTrue: [
		tiling := anInteger odd
			          ifTrue: [ #slice ]
			          ifFalse: [ #dice ] ].
	tiling = #slice ifTrue: [
		self
			lay: heavy
			along: false
			in: aRectangle
			into: boxes.
		^ boxes ].
	tiling = #dice ifTrue: [
		self
			lay: heavy
			along: true
			in: aRectangle
			into: boxes.
		^ boxes ].
	tiling = #binary ifTrue: [
		self split: heavy in: aRectangle into: boxes.
		^ boxes ].
	rows := OrderedCollection new.
	(tiling = #resquarify and: [ (self previousRowsOf: aContainer) isNotNil ])
		ifTrue: [
			self
				lay: heavy
				inPreviousRows: (self previousRowsOf: aContainer)
				of: aRectangle
				into: boxes ]
		ifFalse: [ self lay: heavy inStripsOf: aRectangle into: boxes ].
	result ifNotNil: [ result setTiling: rows of: aContainer ].
	rows := nil.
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
