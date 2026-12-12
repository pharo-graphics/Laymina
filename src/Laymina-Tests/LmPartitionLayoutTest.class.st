"
I test `LmPartitionLayout` (the icicle) and the spans of `LmPartitionRun` it draws: one band per depth, widths proportional to leaf weights, children within the span of their parent, gaps, both directions, and bounds relative to the parent although a child lies outside its parent's box.
Most tests lay out `LmPartitionLayout sampleCollections` (9 classes, 4 levels, weighted by `LmTreeMapLayout methodCounts`).
"
Class {
	#name : 'LmPartitionLayoutTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'helpers' }
LmPartitionLayoutTest >> boundsOf: aSymbol in: aResult [

	^ aResult absoluteBoundsOf: (aResult graph nodeFor: aSymbol)
]

{ #category : 'helpers' }
LmPartitionLayoutTest >> resultOf: aSample [

	^ aSample graph computeLayout
]

{ #category : 'tests' }
LmPartitionLayoutTest >> testBandsHaveEqualThicknessAndFillTheExtent [

	| result |
	result := self resultOf: LmPartitionLayout sampleCollections.
	self assert: result extent equals: 900 @ 300.
	self assert: (self boundsOf: #Collection in: result) top equals: 0.
	self assert: (self boundsOf: #String in: result) bottom closeTo: 300.
	#( #Collection #SequenceableCollection #ArrayedCollection #String ) do: [ :each |
		self assert: (self boundsOf: each in: result) height closeTo: 300 - 3 / 4 ]
]

{ #category : 'tests' }
LmPartitionLayoutTest >> testBoundsAreRelativeToTheParent [

	| result graph node |
	result := self resultOf: LmPartitionLayout sampleCollections.
	graph := result graph.
	node := graph nodeFor: #Array.
	self
		assert: (result boundsOf: node) origin + (result absoluteBoundsOf: node parent) origin
		equals: (result absoluteBoundsOf: node) origin.
	self assert: (result boundsOf: node) top > (result absoluteBoundsOf: node parent) height
]

{ #category : 'tests' }
LmPartitionLayoutTest >> testChildrenCoverTheSpanOfTheirParent [

	| result parent children |
	result := self resultOf: LmPartitionLayout sampleCollections.
	parent := self boundsOf: #SequenceableCollection in: result.
	children := #( #OrderedCollection #ArrayedCollection ) collect: [ :each | self boundsOf: each in: result ].
	self assert: children first left closeTo: parent left.
	self assert: children last right closeTo: parent right.
	self assert: children last left closeTo: children first right + 1.
	children do: [ :each | self assert: each top closeTo: parent bottom + 1 ]
]

{ #category : 'tests' }
LmPartitionLayoutTest >> testLeftRightPutsDepthAlongX [

	| result root child |
	result := self resultOf: LmPartitionLayout sampleCollectionsLeftRight.
	root := self boundsOf: #Collection in: result.
	child := self boundsOf: #SequenceableCollection in: result.
	self assert: root left equals: 0.
	self assert: root height closeTo: 500.
	self assert: child left closeTo: root right + 1.
	self assert: child top closeTo: root top
]

{ #category : 'tests' }
LmPartitionLayoutTest >> testPlaceIsRefused [

	self should: [ LmPartitionLayout new place: nil ] raise: Error
]

{ #category : 'tests' }
LmPartitionLayoutTest >> testRunSpansAreFractionsWithDepths [

	| graph spans |
	graph := LmPartitionLayout sampleCollections graph.
	spans := (LmPartitionRun on: graph weight: [ :model | 1 ]) spans.
	self assert: (spans at: (graph nodeFor: #Collection)) equals: #( 0 1 0 ).
	self assert: (spans at: (graph nodeFor: #HashedCollection)) equals: {
		(3 / 5).
		1.
		1 }.
	self assert: (spans at: (graph nodeFor: #String)) third equals: 3
]

{ #category : 'tests' }
LmPartitionLayoutTest >> testWidthsAreProportionalToLeafWeights [

	| result set dictionary |
	result := self resultOf: LmPartitionLayout sampleCollections.
	set := self boundsOf: #Set in: result.
	dictionary := self boundsOf: #Dictionary in: result.
	"Set weighs 30, Dictionary 90; each span includes a gap of 1."
	self assert: dictionary width + 1 / (set width + 1) closeTo: 3
]

{ #category : 'tests' }
LmPartitionLayoutTest >> testZeroWeightGetsAnEmptySpan [

	| graph result |
	graph := LmGraph new.
	graph nodes: #( #root ) extent: [ :each | 10 @ 10 ] children: [ :each |
		each = #root
			ifTrue: [ #( #a #b ) ]
			ifFalse: [ #(  ) ] ].
	graph layout: (LmPartitionLayout new
		 extent: 100 @ 100;
		 gap: 0;
		 weight: [ :model |
			 model = #a
				 ifTrue: [ 0 ]
				 ifFalse: [ 1 ] ];
		 yourself).
	result := graph computeLayout.
	self assert: (result absoluteBoundsOf: (graph nodeFor: #a)) width equals: 0.
	self assert: (result absoluteBoundsOf: (graph nodeFor: #b)) width closeTo: 100
]
