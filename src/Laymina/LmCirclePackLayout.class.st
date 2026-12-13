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
		'weightScale'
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
LmCirclePackLayout class >> examplePackages [
	"Inspect the result of three packages of classes packed as circles in circles."

	<example>
	^ self sampleWeightedPackages graph computeLayout inspect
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
	(aBuilder number: #weightScale)
		label: 'Weight scale';
		default: 1;
		minimum: 0.01;
		help: 'Radius of a leaf of weight 1 when a weight block is set: a leaf of weight w gets this times the square root of w.'
]

{ #category : 'samples' }
LmCirclePackLayout class >> sampleWeightedPackages [

	<layoutSample>
	^ self newSample
		  name: 'Weighted packages';
		  description: 'Three packages holding their classes, each class a circle whose area is its number of methods.';
		  nodes: #( #Collections #Numbers #Streams );
		  boxes: {
			  (#Collections
			   ->
				   #( #Collection #SequenceableCollection #HashedCollection #OrderedCollection #ArrayedCollection #Array #String #Set #Dictionary )).
			  (#Numbers -> #( #Magnitude #Number #Integer #Float #Fraction #ScaledDecimal )).
			  (#Streams -> #( #Stream #PositionableStream #ReadStream #WriteStream )) };
		  boxLayoutClass: self parameters: {
			  (#weight -> [ :model | LmTreeMapLayout methodCounts at: model ifAbsent: [ 1 ] ]).
			  (#weightScale -> 3) };
		  yourself
]

{ #category : 'describing' }
LmCirclePackLayout class >> usesEdges [

	^ false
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
	weightScale := 1
]

{ #category : 'placing' }
LmCirclePackLayout >> place: aLevel [
	"Pack the nodes of aLevel as circles, gap apart, each in the order of the level touching two circles of the outside of those placed before; each node gets the square around its circle."

	| nodes radii centers placement |
	nodes := aLevel nodes asArray.
	radii := nodes collect: [ :each | self radiusOf: each in: aLevel ].
	centers := (LmCirclePackRun radii: (radii collect: [ :each | each + (gap / 2) ])) centers.
	placement := LmPlacement on: aLevel.
	nodes doWithIndex: [ :node :index |
		placement at: node put: (centers at: index) - (radii at: index) extent: (2 * (radii at: index)) asPoint ].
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
