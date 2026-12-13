"
I lay out a level by drawing its nodes as circles packed tightly: the first ones in the middle, each next one touching two circles on the outside of those already placed. Nested, a compound node laid out by me is the smallest circle around its children, so the drawing shows containment and size; edges are ignored. I am the round counterpart of `LmRectanglePackLayout` (d3 `pack`). See `LmLayout` for what all layouts share.

```
      .-----------------.
     /   (a)   (bb)      \      a container is the smallest
    |  (c)  (  dd  ) (e)  |     circle around its packed
     \    (f)   (g)      /      children, plus its padding
      '-----------------'
```

## Examples

```
LmCirclePackLayout examplePackages
```

`LmBlocGraphBuilder exampleCirclePack` (package `Laymina-Bloc`) shows the Collection hierarchy as circles in circles.

## Design Rationale

- **Bottom-up, like the other layouts.** I pack one level; nesting comes from the engine laying out compound nodes first (`LmLayoutEngine>>layOutBottomUp:with:`). I only change what the container grows around: `contentBoundsOf:` answers the square around the enclosing circle instead of the box around the nodes.
- **Circles are a drawing fact of the result.** `drawsNodesAsCircles` makes the engine record my nodes in `LmLayoutResult>>setCircle:`; routers end edges on the circle (`LmRouter>>clipCircle:from:toward:`), picking keeps to it (`LmLayoutResult>>nodesAt:`) and `LmBlocGraphBuilder>>place:` gives the element a `BlCircleGeometry`. Bounds stay the square around the circle, so the rest of Laymina keeps working on boxes.
- **Size.** Without `weight`, a leaf gets the circle around its box (diameter = diagonal of its extent), so its label fits; with `weight`, the area of a leaf is proportional to its weight (radius = `weightScale` × √weight). A compound node packed by me is already a square: its circle is the inscribed one.

## Usage

1. Users create me (`LmCirclePackLayout new`), set parameters and give me to a container with `LmNodeContainer>>layout:`; nested containers inherit me.
2. My parameters, described by `parameters`:
	- `gap` (4): space between two circles.
	- `order` (#given): #given packs the nodes in the order of the level, #largestFirst the largest first, in the middle (as d3 examples sort by value): about a sixth smaller and denser on the Collection hierarchy.
	- `extent` (nil): nil lays the nodes out bottom-up, each container the circle around its children, the drawing as large as the weights make it; a point sizes the whole tree top-down so that its circle fills a square of the smaller side of the point (see `LmCirclePackTreeRun`). Top-down, the layouts of the nested containers are ignored, as with `LmTreeMapLayout`.
	- `weight` (nil): a block on the model of a leaf answering its weight.
	- `weightScale` (1): radius of a leaf of weight 1.
3. I keep no state between two calls of `place:`; the packing itself is done by an `LmCirclePackRun`.

## Invariants and Assumptions

- Siblings never overlap and are at least `gap` apart; every child lies in the circle inscribed in its container, inside its padding.
- A container that also has an extent of its own larger than its circle is no longer a square: it is drawn as an ellipse.
- No room is kept for the label of a container: `LmBlocGraphBuilder>>placeCircleLabelsOf:` puts it at the top of the circle, inside, where the circle is wide enough, so it may overlap the children just under it; labels that do not fit are hidden.
"
Class {
	#name : 'LmCirclePackLayout',
	#superclass : 'LmLayout',
	#instVars : [
		'gap',
		'weight',
		'weightScale',
		'order',
		'extent'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmCirclePackLayout class >> description [

	^ 'Draws the nodes as circles packed tightly, the first one in the middle, each next one touching two circles of the outside; a compound node is the smallest circle around its children. Edges are ignored.'
]

{ #category : 'examples' }
LmCirclePackLayout class >> exampleFittedPackages [
	"Inspect the result of three packages of classes packed top-down to fill a circle of 500 pixels."

	<example>
	^ self sampleFittedPackages graph computeLayout inspect
]

{ #category : 'examples' }
LmCirclePackLayout class >> examplePackages [
	"Inspect the result of three packages of classes packed as circles in circles."

	<example>
	^ self sampleWeightedPackages graph computeLayout inspect
]

{ #category : 'instances' }
LmCirclePackLayout class >> instanceFitted [
	"A circle packing sizing the whole tree top-down to fill 500 by 500 pixels, the leaves having the area of their number of methods."

	<sampleInstance>
	^ self new
		  weight: [ :model | LmTreeMapLayout methodCounts at: model ifAbsent: [ 1 ] ];
		  extent: 500 @ 500;
		  yourself
]

{ #category : 'instances' }
LmCirclePackLayout class >> instanceWeighted [
	"A circle packing whose leaves have the area of their number of methods."

	<sampleInstance>
	^ self new
		  weight: [ :model | LmTreeMapLayout methodCounts at: model ifAbsent: [ 1 ] ];
		  weightScale: 3;
		  yourself
]

{ #category : 'describing' }
LmCirclePackLayout class >> layoutName [

	^ 'Circle packing'
]

{ #category : 'describing' }
LmCirclePackLayout class >> parametersOn: aBuilder [

	super parametersOn: aBuilder.
	(aBuilder number: #gap)
		label: 'Gap';
		default: 4;
		minimum: 0;
		help: 'Space between two circles.'.
	(aBuilder choice: #order)
		label: 'Order';
		choices: #( #given #largestFirst );
		default: #given;
		help:
			'Order in which circles are packed: given keeps the order of the nodes, largestFirst puts the largest circles first, in the middle, for a denser and rounder drawing.'.
	(aBuilder number: #weightScale)
		label: 'Weight scale';
		default: 1;
		minimum: 0.01;
		help: 'Radius of a leaf of weight 1 when a weight block is set: a leaf of weight w gets this times the square root of w.'
]

{ #category : 'samples' }
LmCirclePackLayout class >> sampleFittedPackages [

	<layoutSample>
	^ self newSample
		  name: 'Weighted packages, fitted to a size';
		  description:
			  'The same packages and classes as "Weighted packages", sized top-down: the whole drawing fills a circle of 500 pixels, each class has the area of its number of methods and each package is the circle around its classes.';
		  nodes: #( #Collections #Numbers #Streams );
		  boxes: {
			  (#Collections
			   ->
				   #( #Collection #SequenceableCollection #HashedCollection #OrderedCollection #ArrayedCollection #Array #String #Set #Dictionary )).
			  (#Numbers -> #( #Magnitude #Number #Integer #Float #Fraction #ScaledDecimal )).
			  (#Streams -> #( #Stream #PositionableStream #ReadStream #WriteStream )) };
		  parameters: {
			  (#weight -> [ :model | LmTreeMapLayout methodCounts at: model ifAbsent: [ 1 ] ]).
			  (#extent -> (500 @ 500)).
			  (#order -> #largestFirst) };
		  yourself
]

{ #category : 'samples' }
LmCirclePackLayout class >> sampleWeightedPackages [

	<layoutSample>
	^ self newSample
		  name: 'Weighted packages';
		  description:
			  'Three packages holding their classes, each class a circle whose area is its number of methods, the largest packed first.';
		  nodes: #( #Collections #Numbers #Streams );
		  boxes: {
			  (#Collections
			   ->
				   #( #Collection #SequenceableCollection #HashedCollection #OrderedCollection #ArrayedCollection #Array #String #Set #Dictionary )).
			  (#Numbers -> #( #Magnitude #Number #Integer #Float #Fraction #ScaledDecimal )).
			  (#Streams -> #( #Stream #PositionableStream #ReadStream #WriteStream )) };
		  parameters: { (#order -> #largestFirst) };
		  boxLayoutClass: self parameters: {
			  (#weight -> [ :model | LmTreeMapLayout methodCounts at: model ifAbsent: [ 1 ] ]).
			  (#weightScale -> 3).
			  (#order -> #largestFirst) };
		  yourself
]

{ #category : 'describing' }
LmCirclePackLayout class >> usesEdges [

	^ false
]

{ #category : 'placing' }
LmCirclePackLayout >> boundsOfDescendantsOf: aContainer from: aPreviousResult into: aResult [
	"Answer the bounds of every node below aContainer, each relative to its parent, sized top-down to fill my extent (see LmCirclePackTreeRun)."

	^ (LmCirclePackTreeRun on: aContainer layout: self) bounds
]

{ #category : 'accessing' }
LmCirclePackLayout >> contentBoundsOf: aPlacement [
	"Answer the square around the smallest circle enclosing the circles of aPlacement, so that the container is a circle around its children."

	| nodes |
	nodes := aPlacement level nodes asArray.
	nodes ifEmpty: [ ^ aPlacement bounds ].
	^ (LmCirclePackRun
		   centers: (nodes collect: [ :each | (aPlacement boundsOf: each) floatCenter ])
		   radii: (nodes collect: [ :each | (aPlacement boundsOf: each) width / 2 ])) enclosingBounds
]

{ #category : 'testing' }
LmCirclePackLayout >> drawsNodesAsCircles [

	^ true
]

{ #category : 'accessing' }
LmCirclePackLayout >> extent [

	^ extent
]

{ #category : 'accessing' }
LmCirclePackLayout >> extent: aPoint [
	"Size the whole tree below my container top-down, so that its circle fills a square of the smaller side of aPoint, the area of each leaf following its weight; nil (the default) lays it out bottom-up, each container around its children."

	extent := aPoint
]

{ #category : 'accessing' }
LmCirclePackLayout >> gap [

	^ gap
]

{ #category : 'accessing' }
LmCirclePackLayout >> gap: aNumber [

	gap := aNumber
]

{ #category : 'initialization' }
LmCirclePackLayout >> initialize [

	super initialize.
	gap := 4.
	weightScale := 1.
	order := #given
]

{ #category : 'placing' }
LmCirclePackLayout >> laidOutExtent [
	"Answer the square my circle fills, top-down."

	^ (extent x min: extent y) asPoint
]

{ #category : 'private' }
LmCirclePackLayout >> leafRadiusOf: aLeaf [
	"Answer the radius of the circle of aLeaf: from the weight of its model when weight is set, otherwise half the diagonal of its extent, so that its box fits in the circle."

	weight ifNotNil: [ ^ ((weight value: aLeaf model) max: 0) sqrt * weightScale ].
	^ aLeaf extent r / 2
]

{ #category : 'accessing' }
LmCirclePackLayout >> order [

	^ order
]

{ #category : 'accessing' }
LmCirclePackLayout >> order: aSymbol [
	"#given packs the nodes in the order of the level; #largestFirst packs the largest circles first, in the middle (as d3 examples sort by value): denser and rounder drawings."

	order := aSymbol
]

{ #category : 'placing' }
LmCirclePackLayout >> place: aLevel [
	"Pack the nodes of aLevel as circles, gap apart, in the order chosen, each touching two circles of the outside of those placed before; each node gets the square around its circle."

	| radii nodes centers placement |
	radii := IdentityDictionary new.
	aLevel nodes do: [ :each | radii at: each put: (self radiusOf: each in: aLevel) ].
	nodes := aLevel nodes asArray.
	order = #largestFirst ifTrue: [ nodes := nodes asSortedCollection: [ :a :b | (radii at: a) >= (radii at: b) ] ].
	nodes := nodes asArray.
	centers := (LmCirclePackRun radii: (nodes collect: [ :each | (radii at: each) + (gap / 2) ])) centers.
	placement := LmPlacement on: aLevel.
	nodes doWithIndex: [ :node :index |
		| radius |
		radius := radii at: node.
		placement at: node put: (centers at: index) - radius extent: (2 * radius) asPoint ].
	^ placement
]

{ #category : 'private' }
LmCirclePackLayout >> radiusOf: aNode in: aLevel [
	"Answer the radius of the circle aNode is drawn as: from the weight of its model when it is a leaf and weight is set, otherwise half the diagonal of its extent, so that its box fits in the circle. A compound node laid out by another circle packing is already a square: its circle is the one inscribed in it."

	| extent |
	(weight isNotNil and: [ aNode isLeaf ]) ifTrue: [ ^ ((weight value: aNode model) max: 0) sqrt * weightScale ].
	extent := aLevel extentOf: aNode.
	(aNode isLeaf not and: [ aNode effectiveLayout drawsNodesAsCircles ]) ifTrue: [ ^ (extent x max: extent y) / 2 ].
	^ extent r / 2
]

{ #category : 'testing' }
LmCirclePackLayout >> sizesNodes [
	"With an extent, I decide the size of every node below my container (see extent:)."

	^ extent isNotNil
]

{ #category : 'accessing' }
LmCirclePackLayout >> weight [

	^ weight
]

{ #category : 'accessing' }
LmCirclePackLayout >> weight: aBlock [
	"A block answering the weight of the model of a leaf: the area of its circle is proportional to it. Nil gives every leaf the circle around its extent."

	weight := aBlock
]

{ #category : 'accessing' }
LmCirclePackLayout >> weightScale [

	^ weightScale
]

{ #category : 'accessing' }
LmCirclePackLayout >> weightScale: aNumber [
	"The radius of a leaf of weight 1, when weight is set: a leaf of weight w gets a radius of aNumber times the square root of w."

	weightScale := aNumber
]
