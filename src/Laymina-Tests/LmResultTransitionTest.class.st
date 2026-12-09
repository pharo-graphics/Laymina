Class {
	#name : 'LmResultTransitionTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'helpers' }
LmResultTransitionTest >> resultOf: aCollectionOfModels edges: aCollectionOfPairs from: aResult [
	"Lay out a tree of aCollectionOfModels joined by aCollectionOfPairs (source model -> target model), from aResult (or nil)."

	| graph |
	graph := LmGraph new.
	graph nodes: aCollectionOfModels extent: [ :each | 40 @ 20 ].
	aCollectionOfPairs do: [ :each | graph addEdgeFromModel: each key toModel: each value ].
	graph layout: LmTreeLayout new.
	^ graph computeLayoutFrom: aResult
]

{ #category : 'tests' }
LmResultTransitionTest >> testChildrenMoveWithTheirParent [
	"Relative bounds are interpolated: a child that keeps its place in its parent keeps it all along, while the parent moves."

	| build first second transition |
	build := [ :order :previous |
		         | graph |
		         graph := LmGraph new.
		         graph nodes: order extent: [ :each | 40 @ 20 ] children: [ :each |
			         each = #p
				         ifTrue: [ #( #p1 ) ]
				         ifFalse: [ #(  ) ] ].
		         graph computeLayoutFrom: previous ].
	first := build value: #( #p #q ) value: nil.
	second := build value: #( #q #p ) value: nil.
	transition := LmResultTransition from: first to: second.
	self assert: (transition boundsOfModel: #p1 at: 0.5) equals: (first boundsOfModel: #p1).
	self
		assert: (transition absoluteBoundsOfModel: #p1 at: 0.5) origin - (transition absoluteBoundsOfModel: #p at: 0.5) origin
		equals: (first boundsOfModel: #p1) origin
]

{ #category : 'tests' }
LmResultTransitionTest >> testEdgesArePairedByTheirEnds [

	| pairs |
	pairs := self transition edgePairs collect: [ :pair |
		         pair collect: [ :edge | edge ifNotNil: [ edge source model -> edge target model ] ] ].
	self assert: pairs size equals: 3.
	self assert: (pairs includes: {
		 (#a -> #b).
		 (#a -> #b) }).
	self assert: (pairs includes: {
		 nil.
		 (#a -> #d) }).
	self assert: (pairs includes: {
		 (#a -> #c).
		 nil })
]

{ #category : 'tests' }
LmResultTransitionTest >> testEndsAreTheTwoResults [

	| transition |
	transition := self transition.
	#( #a #b ) do: [ :each |
		self assert: (transition absoluteBoundsOfModel: each at: 0) equals: (transition from absoluteBoundsOfModel: each).
		self assert: (transition absoluteBoundsOfModel: each at: 1) equals: (transition to absoluteBoundsOfModel: each) ].
	self assert: (transition extentAt: 0) equals: transition from extent.
	self assert: (transition extentAt: 1) equals: transition to extent.
	transition edgePairs do: [ :each |
		each first ifNotNil: [ :edge |
			self assert: (transition absolutePointsOf: each at: 0) equals: (transition from absolutePointsOf: edge) ].
		each second ifNotNil: [ :edge |
			self assert: (transition absolutePointsOf: each at: 1) equals: (transition to absolutePointsOf: edge) ] ]
]

{ #category : 'tests' }
LmResultTransitionTest >> testKeptNodeIsHalfwayAtHalf [

	| first second transition |
	first := self resultOf: #( #a #b ) edges: { (#a -> #b) } from: nil.
	second := self resultOf: #( #a #b ) edges: { (#b -> #a) } from: nil.
	transition := LmResultTransition from: first to: second.
	#( #a #b ) do: [ :each |
		self
			assert: (transition absoluteBoundsOfModel: each at: 0.5) center
			equals: (first absoluteBoundsOfModel: each) center + (second absoluteBoundsOfModel: each) center / 2.
		self assert: (transition opacityOfModel: each at: 0.5) equals: 1 ]
]

{ #category : 'tests' }
LmResultTransitionTest >> testNodesAppearAndDisappear [

	| transition |
	transition := self transition.
	self assertCollection: transition models hasSameElements: #( #a #b #c #d ).
	self assert: (transition opacityOfModel: #d at: 0) equals: 0.
	self assert: (transition opacityOfModel: #d at: 0.25) equals: 0.25.
	self assert: (transition opacityOfModel: #c at: 0.25) equals: 0.75.
	self assert: (transition absoluteBoundsOfModel: #d at: 0.3) equals: (transition to absoluteBoundsOfModel: #d).
	self assert: (transition absoluteBoundsOfModel: #c at: 0.3) equals: (transition from absoluteBoundsOfModel: #c)
]

{ #category : 'tests' }
LmResultTransitionTest >> testResampleSpreadsPointsAlongTheRoute [

	| points |
	points := LmResultTransition new
		          resample: {
			          (0 @ 0).
			          (10 @ 0).
			          (10 @ 10) }
		          to: 5.
	self assert: points equals: {
		(0 @ 0).
		(5 @ 0).
		(10 @ 0).
		(10 @ 5).
		(10 @ 10) }
]

{ #category : 'helpers' }
LmResultTransitionTest >> transition [
	"From a tree a -> b, a -> c to a tree a -> b, a -> d."

	| first |
	first := self
		         resultOf: #( #a #b #c )
		         edges: {
			         (#a -> #b).
			         (#a -> #c) }
		         from: nil.
	^ LmResultTransition from: first to: (self
		   resultOf: #( #a #b #d )
		   edges: {
			   (#a -> #b).
			   (#a -> #d) }
		   from: first)
]
