"
I bring a layered drawing into a width, for `LmSugiyamaLayout` with a `maximumLayerWidth`. The layering keeps each layer within the width (`LmWidthBoundedLayerer`), but coordinate assignment aligns vertices into vertical blocks so that long edges are straight, and that spreads the drawing: on the Monticello sample, layers counting 1304 at most gave a drawing 2623 wide. Once the centers are known, I move the vertices of each layer along it so that the drawing keeps within the width.

```
   after coordinates (too wide)         after fitting into the width
   |                        |           |              |
   [r]                                  [r]
         [a]      [b]       [c]           [a]  [b]  [c]
   |<----------- 520 ------>|           |<--- 300 --->|
```

## Examples

```
LmLayerFitting exampleFan
```

## Design Rationale

- **Scale, then pack.** Each vertex aims at its x scaled down to the width, so the drawing keeps its shape; a pass from the left keeps vertices their separation apart (`LmLayering>>separationBetween:and:nodeGap:`, edge gap for bends), a pass from the right keeps them within the width.
- **The order in each layer is kept**, so the crossings do not change; long edges get bends where their vertical blocks are broken, the price of the width.
- **A layer that cannot fit** (its vertices and separations wider than the width) is packed in the middle of the width: the drawing is then as wide as that layer.
- I do nothing when the drawing already fits, so a width limit larger than the drawing changes nothing.

## Usage

`LmSugiyamaLayout>>fitLayersOf:centers:` creates me with `layering:centers:width:nodeGap:` when its `maximumLayerWidth` is positive, after coordinate assignment and before layer compaction, without clusters, and sends `run` once; I change the centers in place and are not reused.

## Implementation Notes

- Centers are those of the layout before it is oriented (layers as rows); with layers as columns the width is the height of the drawing.
- Each layer costs two passes over its vertices: linear in the vertices and bends.
"
Class {
	#name : 'LmLayerFitting',
	#superclass : 'Object',
	#instVars : [
		'layering',
		'centers',
		'width',
		'nodeGap'
	],
	#category : 'Laymina-Layouts-Sugiyama',
	#package : 'Laymina',
	#tag : 'Layouts-Sugiyama'
}

{ #category : 'examples' }
LmLayerFitting class >> exampleFan [
	"Inspect the centers of the fan once fitted into 300: the children move closer, keeping their order and 40 apart at least."

	<example>
	| fitting |
	fitting := self instanceFan.
	fitting run.
	^ fitting centers inspect
]

{ #category : 'instances' }
LmLayerFitting class >> instanceFan [
	"A fitting into 300 of a root above six children 20 @ 10, the children 100 apart: 520 wide before fitting."

	<sampleInstance>
	| graph level layering centers |
	graph := LmGraph new.
	graph nodes: #( #r #a #b #c #d #e #f ) extent: [ :each | 20 @ 10 ].
	#( #a #b #c #d #e #f ) do: [ :each | graph addEdgeFromModel: #r toModel: each ].
	level := LmLevel childrenOf: graph.
	layering := LmLayering
		            level: level
		            layers: (LmLongestPathLayerer new layersOf: level connections: level connections)
		            connections: level connections.
	centers := IdentityDictionary new.
	layering layers doWithIndex: [ :layer :row |
		layer doWithIndex: [ :each :index | centers at: each put: index - 1 * 100 + 10 @ (row * 50) ] ].
	^ self
		  layering: layering
		  centers: centers
		  width: 300
		  nodeGap: 20
]

{ #category : 'instance creation' }
LmLayerFitting class >> layering: aLayering centers: aDictionary width: aWidth nodeGap: aGap [
	"Answer a fitting of the vertices of aLayering, whose centers aDictionary holds (vertex -> center, layers as rows), into aWidth."

	^ self new
		  setLayering: aLayering
		  centers: aDictionary
		  width: aWidth
		  nodeGap: aGap
]

{ #category : 'accessing' }
LmLayerFitting >> centers [
	"Answer the centers of the vertices (vertex -> center), changed in place by run."

	^ centers
]

{ #category : 'private' }
LmLayerFitting >> fit: aLayer targets: aCollection [
	"Place the vertices of aLayer, left to right, as close as possible to their targets (x of their centers, the width starting at 0), at least their separation apart and within the width."

	| xs |
	xs := aCollection asArray copy.
	xs at: 1 put: (xs first max: (self halfWidthOf: aLayer first)).
	2 to: aLayer size do: [ :index |
	xs at: index put: ((xs at: index) max: (xs at: index - 1) + (self separationAt: index - 1 in: aLayer)) ].
	xs at: xs size put: (xs last min: width - (self halfWidthOf: aLayer last)).
	aLayer size - 1 to: 1 by: -1 do: [ :index |
	xs at: index put: ((xs at: index) min: (xs at: index + 1) - (self separationAt: index in: aLayer)) ].
	xs first - (self halfWidthOf: aLayer first) < 0 ifTrue: [ xs := self packed: aLayer ].
	aLayer doWithIndex: [ :each :index | centers at: each put: (xs at: index) @ (centers at: each) y ]
]

{ #category : 'private' }
LmLayerFitting >> halfWidthOf: aVertex [

	^ (layering extentOf: aVertex) x / 2
]

{ #category : 'private' }
LmLayerFitting >> leftOfAll [

	^ layering layers
		  inject: Float infinity
		  into: [ :min :layer | layer inject: min into: [ :each :vertex | each min: (self xOf: vertex) - (self halfWidthOf: vertex) ] ]
]

{ #category : 'private' }
LmLayerFitting >> packed: aLayer [
	"Answer the x of the vertices of aLayer packed at their separation, centered in the width, for a layer too wide to fit."

	| xs span |
	xs := OrderedCollection with: 0.
	2 to: aLayer size do: [ :index | xs add: xs last + (self separationAt: index - 1 in: aLayer) ].
	span := xs last + (self halfWidthOf: aLayer first) + (self halfWidthOf: aLayer last).
	^ xs collect: [ :each | each + (self halfWidthOf: aLayer first) + (width - span / 2) ] as: Array
]

{ #category : 'private' }
LmLayerFitting >> rightOfAll [

	^ layering layers
		  inject: Float infinity negated
		  into: [ :max :layer | layer inject: max into: [ :each :vertex | each max: (self xOf: vertex) + (self halfWidthOf: vertex) ] ]
]

{ #category : 'running' }
LmLayerFitting >> run [
	"When the drawing is wider than my width, move the vertices of each layer along it into the width: each goes as close as it can to its place scaled down to the width, keeping its order and the separation from its neighbors. A layer that cannot fit is packed, centered in the width."

	| left right scale |
	left := self leftOfAll.
	right := self rightOfAll.
	right - left <= width ifTrue: [ ^ self ].
	scale := width / (right - left).
	layering layers do: [ :layer |
		layer ifNotEmpty: [ self fit: layer targets: (layer collect: [ :each | (self xOf: each) - left * scale ]) ] ]
]

{ #category : 'private' }
LmLayerFitting >> separationAt: anIndex in: aLayer [

	^ layering separationBetween: (aLayer at: anIndex) and: (aLayer at: anIndex + 1) nodeGap: nodeGap
]

{ #category : 'initialization' }
LmLayerFitting >> setLayering: aLayering centers: aDictionary width: aWidth nodeGap: aGap [

	layering := aLayering.
	centers := aDictionary.
	width := aWidth.
	nodeGap := aGap
]

{ #category : 'private' }
LmLayerFitting >> xOf: aVertex [

	^ (centers at: aVertex) x
]
