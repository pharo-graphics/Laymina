"
I check what `LmEdgeRoute` derives from its points, such as the direction in which it reaches its end.
"
Class {
	#name : 'LmEdgeRouteTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'helpers' }
LmEdgeRouteTest >> routeThrough: aCollectionOfPoints [

	| graph |
	graph := LmGraph new.
	graph nodes: #( #a #b ) extent: [ :each | 1 @ 1 ].
	graph addEdgeFromModel: #a toModel: #b.
	^ LmEdgeRoute edge: graph edges first points: aCollectionOfPoints container: graph
]

{ #category : 'tests' }
LmEdgeRouteTest >> testEndDirectionFollowsTheLastSegment [

	self
		assert: (self routeThrough: {
			 (0 @ 0).
			 (10 @ 0).
			 (10 @ 20) }) endDirection
		equals: 0 @ 1
]

{ #category : 'tests' }
LmEdgeRouteTest >> testEndDirectionHasLengthOne [

	self
		assert: (self routeThrough: {
			 (0 @ 0).
			 (30 @ 40) }) endDirection
		equals: 0.6 @ 0.8
]

{ #category : 'tests' }
LmEdgeRouteTest >> testEndDirectionOfARouteWithoutLengthIsZero [

	self
		assert: (self routeThrough: {
			 (5 @ 5).
			 (5 @ 5) }) endDirection
		equals: 0 @ 0
]

{ #category : 'tests' }
LmEdgeRouteTest >> testEndDirectionSkipsAnEmptyLastSegment [

	self
		assert: (self routeThrough: {
			 (0 @ 0).
			 (0 @ 10).
			 (0 @ 10) }) endDirection
		equals: 0 @ 1
]
