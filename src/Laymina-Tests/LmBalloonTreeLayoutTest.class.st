Class {
	#name : 'LmBalloonTreeLayoutTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'private' }
LmBalloonTreeLayoutTest >> centersIn: aGraph with: aLayout [
	"Answer the center of each model of aGraph placed by aLayout, before the engine moves the drawing."

	| level placement centers |
	level := LmLevel childrenOf: aGraph.
	placement := aLayout place: level.
	centers := Dictionary new.
	level nodes do: [ :each | centers at: each model put: (placement centerOf: each) ].
	^ centers
]

{ #category : 'private' }
LmBalloonTreeLayoutTest >> graphWithEdges: anArray [
	"Answer a graph of 10 @ 10 nodes with an edge for each pair of anArray, nodes in their order of appearance."

	| graph |
	graph := LmGraph new.
	graph nodes: (anArray flatCollect: [ :each | each ] as: OrderedCollection) removeDuplicates extent: [ :each | 10 @ 10 ].
	anArray do: [ :each | graph addEdgeFromModel: each first toModel: each last ].
	^ graph
]

{ #category : 'tests' }
LmBalloonTreeLayoutTest >> testChildrenAreAtTheSameDistanceFromTheirParent [

	| centers distances |
	centers := self centersIn: self twoLevelTree with: LmBalloonTreeLayout new.
	distances := #( #a1 #a2 #a3 ) collect: [ :each | ((centers at: each) distanceTo: (centers at: #a)) roundTo: 0.001 ].
	self assert: distances asSet size equals: 1.
	self assert: distances first > 0
]

{ #category : 'tests' }
LmBalloonTreeLayoutTest >> testChildrenLeaveTheSideOfTheirParentFree [

	| centers towardParent |
	centers := self centersIn: self twoLevelTree with: LmBalloonTreeLayout new.
	towardParent := (centers at: #r) - (centers at: #a).
	#( #a1 #a2 #a3 ) do: [ :each |
		| towardChild cosine |
		towardChild := (centers at: each) - (centers at: #a).
		cosine := (towardParent dotProduct: towardChild) / (towardParent r * towardChild r).
		self assert: cosine < 30 degreesToRadians cos ]
]

{ #category : 'tests' }
LmBalloonTreeLayoutTest >> testMinimumRadiusKeepsChildrenAway [

	| centers |
	centers := self centersIn: self twoLevelTree with: (LmBalloonTreeLayout new
		            minimumRadius: 300;
		            yourself).
	self assert: ((centers at: #a) distanceTo: (centers at: #r)) >= 300.
	self assert: ((centers at: #a1) distanceTo: (centers at: #a)) >= 300
]

{ #category : 'tests' }
LmBalloonTreeLayoutTest >> testSeveralRootsSurroundTheCenter [

	| centers |
	centers := self centersIn: (self graphWithEdges: #( #( #r #a ) #( #s #b ) )) with: LmBalloonTreeLayout new.
	self assert: ((centers at: #r) r roundTo: 0.001) equals: ((centers at: #s) r roundTo: 0.001).
	self assert: (centers at: #r) r > 0
]

{ #category : 'tests' }
LmBalloonTreeLayoutTest >> testSiblingSubtreesDoNotOverlap [

	| graph result bounds |
	graph := LmLayout classHierarchyOf: LmLayout collectionClasses.
	graph layout: LmBalloonTreeLayout new.
	result := graph computeLayout.
	bounds := graph nodes collect: [ :each | result boundsOfModel: each model ].
	bounds doWithIndex: [ :each :index | index + 1 to: bounds size do: [ :other | self deny: (each intersects: (bounds at: other)) ] ]
]

{ #category : 'tests' }
LmBalloonTreeLayoutTest >> testSingleRootIsAtTheCenter [

	| centers |
	centers := self centersIn: self twoLevelTree with: LmBalloonTreeLayout new.
	self assert: (centers at: #r) equals: 0 @ 0
]

{ #category : 'tests' }
LmBalloonTreeLayoutTest >> testSubtreeOfMoreChildrenGetsALargerRing [

	| edges centers |
	edges := OrderedCollection new.
	edges
		add: #( #r #a );
		add: #( #r #b ).
	1 to: 12 do: [ :each |
		edges add: {
			#a.
			('a{1}' format: { each }) asSymbol } ].
	edges
		add: #( #b #b1 );
		add: #( #b #b2 ).
	centers := self centersIn: (self graphWithEdges: edges asArray) with: LmBalloonTreeLayout new.
	self assert: ((centers at: #a1) distanceTo: (centers at: #a)) > ((centers at: #b1) distanceTo: (centers at: #b))
]

{ #category : 'private' }
LmBalloonTreeLayoutTest >> twoLevelTree [

	^ self graphWithEdges:
		  #( #( #r #a ) #( #r #b ) #( #r #c ) #( #a #a1 ) #( #a #a2 ) #( #a #a3 ) #( #b #b1 ) #( #b #b2 ) #( #c #c1 ) )
]
