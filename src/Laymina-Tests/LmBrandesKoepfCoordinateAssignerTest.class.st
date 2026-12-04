"
I check `LmBrandesKoepfCoordinateAssigner` on small layerings given layer by layer: long edges straight, parents centered, inner segments of long edges winning conflicts, gaps kept; and on the large sample of `LmSugiyamaLayout`.
"
Class {
	#name : 'LmBrandesKoepfCoordinateAssignerTest',
	#superclass : 'LmLayeringTestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'helpers' }
LmBrandesKoepfCoordinateAssignerTest >> centersOf: aLayering [

	^ LmBrandesKoepfCoordinateAssigner new centersOf: aLayering nodeGap: 10 layerGap: 20
]

{ #category : 'tests - alignment' }
LmBrandesKoepfCoordinateAssignerTest >> centersOf: aLayering alignment: aSymbol [

	^ LmBrandesKoepfCoordinateAssigner new
		  alignment: aSymbol;
		  centersOf: aLayering nodeGap: 10 layerGap: 20
]

{ #category : 'helpers' }
LmBrandesKoepfCoordinateAssignerTest >> dummiesOf: aLayering [

	^ (aLayering layers flatCollect: [ :each | each ]) select: [ :each | each isDummyVertex ]
]

{ #category : 'helpers' }
LmBrandesKoepfCoordinateAssignerTest >> largeLayering [
	"Answer the layering of the large sample of LmSugiyamaLayout, its crossings reduced."

	| layering |
	layering := LmSugiyamaLayoutTest new layeringOf: LmSugiyamaLayout sampleLargeGraph graph.
	LmMedianCrossingReducer new reduce: layering sweeps: 8.
	^ layering
]

{ #category : 'tests - alignment' }
LmBrandesKoepfCoordinateAssignerTest >> testAlignmentIsBalancedByDefault [

	self assert: LmBrandesKoepfCoordinateAssigner new alignment equals: #balanced
]

{ #category : 'tests - alignment' }
LmBrandesKoepfCoordinateAssignerTest >> testAlignmentsCanDiffer [

	| layering xs |
	layering := LmLayering instanceWithLongEdge.
	xs := #( #upLeft #upRight #downLeft #downRight #balanced ) collect: [ :each |
		      | centers |
		      centers := self centersOf: layering alignment: each.
		      layering level nodes collect: [ :node | (centers at: node) x ] ].
	self assert: xs asSet size > 1
]

{ #category : 'tests' }
LmBrandesKoepfCoordinateAssignerTest >> testCentersAreDeterministic [

	| first second firstCenters secondCenters |
	first := self largeLayering.
	second := self largeLayering.
	firstCenters := self centersOf: first.
	secondCenters := self centersOf: second.
	self
		assert: (first layers flatCollect: [ :layer | layer collect: [ :each | (firstCenters at: each) x ] ])
		equals: (second layers flatCollect: [ :layer | layer collect: [ :each | (secondCenters at: each) x ] ])
]

{ #category : 'tests' }
LmBrandesKoepfCoordinateAssignerTest >> testDrawingStartsAtZero [

	| layering centers |
	layering := self largeLayering.
	centers := self centersOf: layering.
	self
		assert:
		(centers keys inject: Float infinity into: [ :min :each | min min: (centers at: each) x - ((layering extentOf: each) x / 2) ])
		equals: 0
]

{ #category : 'tests' }
LmBrandesKoepfCoordinateAssignerTest >> testDummiesOfALongEdgeShareOneX [

	| layering centers |
	layering := self layeringOf: #( #( #a #s ) #( #c ) #( #d ) #( #e #t ) ) edges: #( #( #a #c ) #( #c #d ) #( #d #e ) #( #s #t ) ).
	centers := self centersOf: layering.
	self assert: ((self dummiesOf: layering) collect: [ :each | (centers at: each) x ] as: Set) size equals: 1
]

{ #category : 'tests' }
LmBrandesKoepfCoordinateAssignerTest >> testInnerSegmentWinsOverACrossingSegment [
	"The long edge from s to t and the edges x-y cross between layers 2 and 3: the long edge stays straight, x and y give way."

	| layering centers |
	layering := self layeringOf: #( #( #a #s ) #( #x ) #( #y ) #( #t ) ) edges: #( #( #a #x ) #( #x #y ) #( #s #t ) ).
	layering layerAt: 3 put: (layering layers at: 3) reversed.
	self assert: (self namesOfLayersOf: layering) equals: #( #( #a #s ) #( #x #dummy ) #( #dummy #y ) #( #t ) ).
	centers := self centersOf: layering.
	self assert: ((self dummiesOf: layering) collect: [ :each | (centers at: each) x ] as: Set) size equals: 1
]

{ #category : 'tests' }
LmBrandesKoepfCoordinateAssignerTest >> testLongEdgesOfTheLargeSampleAreVertical [

	| layering centers |
	layering := self largeLayering.
	centers := self centersOf: layering.
	(self dummiesOf: layering) do: [ :dummy |
		(layering successorsOf: dummy) do: [ :lower |
			lower isDummyVertex ifTrue: [ self assert: ((centers at: lower) x - (centers at: dummy) x) abs < 0.001 ] ] ]
]

{ #category : 'tests' }
LmBrandesKoepfCoordinateAssignerTest >> testNeighborsKeepTheirGap [

	| layering centers |
	layering := self largeLayering.
	centers := self centersOf: layering.
	layering layers do: [ :layer |
		layer overlappingPairsDo: [ :left :right |
			| gap |
			gap := (centers at: right) x - (centers at: left) x - ((layering extentOf: left) x + (layering extentOf: right) x / 2).
			self assert: gap >= 9.999 ] ]
]

{ #category : 'tests - alignment' }
LmBrandesKoepfCoordinateAssignerTest >> testOneAlignmentGivesTheCentersOfThatRun [

	| layering centers run |
	layering := LmLayering instanceWithLongEdge.
	#( #upLeft #upRight #downLeft #downRight ) do: [ :each |
		centers := self centersOf: layering alignment: each.
		run := LmBrandesKoepfRun
			       on: layering
			       gap: 10
			       downward: (#( #upLeft #upRight ) includes: each)
			       leftToRight: (#( #upLeft #downLeft ) includes: each).
		run := run xs.
		layering level nodes do: [ :a |
			layering level nodes do: [ :b | self assert: (centers at: a) x - (centers at: b) x closeTo: (run at: a) - (run at: b) ] ] ]
]

{ #category : 'tests - alignment' }
LmBrandesKoepfCoordinateAssignerTest >> testOneAlignmentStartsAtZero [

	| layering centers |
	layering := LmLayering instanceWithLongEdge.
	centers := self centersOf: layering alignment: #upRight.
	self assert: (layering level nodes
		 inject: Float infinity
		 into: [ :min :each | min min: (centers at: each) x - ((layering extentOf: each) x / 2) ]) >= 0
]

{ #category : 'tests' }
LmBrandesKoepfCoordinateAssignerTest >> testParentIsCenteredOverItsTwoChildren [

	| layering centers |
	layering := self layeringOf: #( #( #p ) #( #a #b ) ) edges: #( #( #p #a ) #( #p #b ) ).
	centers := self centersOf: layering.
	self
		assert: (centers at: (self vertexFor: #p in: layering)) x
		equals: (centers at: (self vertexFor: #a in: layering)) x + (centers at: (self vertexFor: #b in: layering)) x / 2
]
