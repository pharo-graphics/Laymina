"
I check `LmLayerFitting`: a drawing wider than the width is brought into it, each layer keeping the order and the separation of its vertices; a narrower drawing is left alone; a layer that cannot fit is packed in the middle of the width.
"
Class {
	#name : 'LmLayerFittingTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'helpers' }
LmLayerFittingTest >> centersOf: aLayering spread: aNumber [
	"Answer centers putting the vertices of each layer aNumber apart, from 10."

	| centers |
	centers := IdentityDictionary new.
	aLayering layers doWithIndex: [ :layer :row |
		layer doWithIndex: [ :each :index | centers at: each put: index - 1 * aNumber + 10 @ (row * 50) ] ].
	^ centers
]

{ #category : 'helpers' }
LmLayerFittingTest >> fanLayering [
	"Answer a layering of r above six children a to f, 20 @ 10 each."

	| graph level |
	graph := LmGraph new.
	graph nodes: #( #r #a #b #c #d #e #f ) extent: [ :each | 20 @ 10 ].
	#( #a #b #c #d #e #f ) do: [ :each | graph addEdgeFromModel: #r toModel: each ].
	level := LmLevel childrenOf: graph.
	^ LmLayering
		  level: level
		  layers: (LmLongestPathLayerer new layersOf: level connections: level connections)
		  connections: level connections
]

{ #category : 'helpers' }
LmLayerFittingTest >> fit: aLayering centers: aDictionary width: aWidth [

	(LmLayerFitting
		 layering: aLayering
		 centers: aDictionary
		 width: aWidth
		 nodeGap: 20) run
]

{ #category : 'tests' }
LmLayerFittingTest >> testLayerTooWideIsPackedInTheMiddle [

	| layering centers row xs |
	layering := self fanLayering.
	centers := self centersOf: layering spread: 100.
	self fit: layering centers: centers width: 100.
	row := layering layers at: 2.
	xs := row collect: [ :each | (centers at: each) x ].
	xs overlappingPairsDo: [ :left :right | self assert: right - left equals: 40 ].
	self assert: xs first - 10 + (xs last + 10) / 2 equals: 50
]

{ #category : 'tests' }
LmLayerFittingTest >> testMaximumLayerWidthKeepsTheDrawingWithinIt [

	| graph natural |
	natural := LmSugiyamaLayout samplePackages graph computeLayout bounds width.
	graph := LmSugiyamaLayout samplePackages graph.
	graph layout maximumLayerWidth: natural / 2.
	self assert: graph computeLayout bounds width <= (natural / 2 + 0.001)
]

{ #category : 'tests' }
LmLayerFittingTest >> testNarrowDrawingIsLeftAlone [

	| layering centers before |
	layering := self fanLayering.
	centers := self centersOf: layering spread: 40.
	before := centers copy.
	self fit: layering centers: centers width: 1000.
	self assert: centers equals: before
]

{ #category : 'tests' }
LmLayerFittingTest >> testWideDrawingFitsTheWidthKeepingOrderAndGaps [

	| layering centers row xs |
	layering := self fanLayering.
	centers := self centersOf: layering spread: 100.
	self fit: layering centers: centers width: 300.
	row := layering layers at: 2.
	xs := row collect: [ :each | (centers at: each) x ].
	self assert: xs first - 10 >= 0.
	self assert: xs last + 10 <= 300.
	xs overlappingPairsDo: [ :left :right | self assert: right - left >= 40 ]
]
