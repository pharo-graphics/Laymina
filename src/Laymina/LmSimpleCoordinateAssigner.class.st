"
I am the coordinate assignment phase of `LmSugiyamaLayout`: layers become rows, each as tall as its tallest vertex and a layer gap apart; within a row the order is kept with at least the node gap between neighbors, and a few passes pull each vertex toward the mean of its neighbors in the adjacent row.

## Examples

```
LmSimpleCoordinateAssigner exampleLongEdge
```

## Design Rationale

- Each alignment pass averages a left-to-right and a right-to-left greedy placement; both respect the gaps, so their mean does too, and it does not drift to one side.
- This is simpler than Brandes-Koepf, which can replace me for straighter long edges.

## Usage

`LmSugiyamaLayout` holds me and sends `centersOf:nodeGap:layerGap:`, which answers the center of each vertex. I am stateless.
"
Class {
	#name : 'LmSimpleCoordinateAssigner',
	#superclass : 'Object',
	#category : 'Laymina-Layouts-Sugiyama',
	#package : 'Laymina',
	#tag : 'Layouts-Sugiyama'
}

{ #category : 'examples' }
LmSimpleCoordinateAssigner class >> exampleLongEdge [
	"Inspect the centers of the vertices of a layering with a long edge, its dummy vertex included."

	<example>
	^ (self instanceDefault centersOf: LmLayering instanceWithLongEdge nodeGap: 20 layerGap: 40) inspect
]

{ #category : 'instances' }
LmSimpleCoordinateAssigner class >> instanceDefault [

	<sampleInstance>
	^ self new
]

{ #category : 'private' }
LmSimpleCoordinateAssigner >> align: aLayer toward: aBlock separation: aSeparationBlock in: aDictionary [
	"Move each vertex of aLayer toward the mean center of its neighbors (answered by aBlock), keeping the order and the smallest distance between neighbor centers (answered by aSeparationBlock): the result is the mean of a left-to-right and a right-to-left greedy placement, which both respect the distances. Means are floats: exact fractions would grow at each pass."

	| wanted fromLeft fromRight |
	aLayer ifEmpty: [ ^ self ].
	wanted := aLayer collect: [ :each |
		          | neighbors |
		          neighbors := aBlock value: each.
		          neighbors
			          ifEmpty: [ aDictionary at: each ]
			          ifNotEmpty: [
			          (neighbors inject: 0 into: [ :sum :neighbor | sum + (aDictionary at: neighbor) ]) / neighbors size asFloat ] ].
	fromLeft := wanted copy.
	2 to: aLayer size do: [ :index |
		fromLeft
			at: index
			put:
			((fromLeft at: index) max:
				 (fromLeft at: index - 1) + (aSeparationBlock value: (aLayer at: index - 1) value: (aLayer at: index))) ].
	fromRight := wanted copy.
	aLayer size - 1 to: 1 by: -1 do: [ :index |
		fromRight
			at: index
			put:
			((fromRight at: index) min:
				 (fromRight at: index + 1) - (aSeparationBlock value: (aLayer at: index) value: (aLayer at: index + 1))) ].
	aLayer doWithIndex: [ :each :index | aDictionary at: each put: (fromLeft at: index) + (fromRight at: index) / 2.0 ]
]

{ #category : 'private' }
LmSimpleCoordinateAssigner >> centersFrom: aDictionary of: aLayering layerGap: aLayerGap [
	"Each layer is as tall as its tallest vertex; vertices are centered in it."

	| centers top |
	centers := IdentityDictionary new.
	top := 0.
	aLayering layers do: [ :layer |
		| height |
		height := layer inject: 0 into: [ :max :each | max max: (aLayering extentOf: each) y ].
		layer do: [ :each | centers at: each put: (aDictionary at: each) @ (top + (height / 2.0)) ].
		top := top + height + aLayerGap ].
	^ centers
]

{ #category : 'assigning' }
LmSimpleCoordinateAssigner >> centersOf: aLayering nodeGap: aGap layerGap: aLayerGap [
	"Answer an IdentityDictionary mapping each vertex of aLayering to its center. Layers are rows from top to bottom; within a row the order of the layering is kept, with at least aGap between neighbors. A few passes move each vertex toward the mean of its neighbors in the adjacent row."

	| xs separation |
	xs := IdentityDictionary new.
	aLayering layers do: [ :each |
		self
			pack: each
			of: aLayering
			gap: aGap
			into: xs ].
	separation := [ :left :right | (aLayering extentOf: left) x + (aLayering extentOf: right) x / 2.0 + aGap ].
	4 timesRepeat: [
		2 to: aLayering layers size do: [ :each |
			self
				align: (aLayering layers at: each)
				toward: [ :vertex | aLayering predecessorsOf: vertex ]
				separation: separation
				in: xs ].
		aLayering layers size - 1 to: 1 by: -1 do: [ :each |
			self
				align: (aLayering layers at: each)
				toward: [ :vertex | aLayering successorsOf: vertex ]
				separation: separation
				in: xs ] ].
	^ self centersFrom: xs of: aLayering layerGap: aLayerGap
]

{ #category : 'private' }
LmSimpleCoordinateAssigner >> pack: aLayer of: aLayering gap: aGap into: aDictionary [
	"Put the vertices of aLayer side by side from 0."

	| x |
	x := 0.
	aLayer do: [ :each |
		| width |
		width := (aLayering extentOf: each) x.
		aDictionary at: each put: x + (width / 2.0).
		x := x + width + aGap ]
]
